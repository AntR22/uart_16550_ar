-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.vhdl_utils.all;
use work.constants.all;

entity interrupt_controller is
  port (
    clk : in std_logic; -- 300 MHz clock input
    rst : in std_logic; -- master reset (MR in datasheet)

    -- intr event signals
    i_modem_status_intr       : in std_logic; -- pulsed high on reg value change
    i_transmit_hold_reg_empty : in std_logic; -- held until char not empty
    i_receiver_line_status    : in std_logic; -- held high until OE, PE, FE and BI are low 
    i_received_data_avail     : in std_logic; -- held until rxfifo goes back below trigger level
    i_char_timeout_indic      : in std_logic; -- held until receiver reads rx

    -- all acks pulsed high for one cc
    i_ack_rda_intr         : in std_logic;
    i_ack_modem_intr       : in std_logic;
    i_ack_line_status_intr : in std_logic;
    i_ack_transmit_intr    : in std_logic;

    i_interrupt_en_reg    : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    o_interrupt_ident_reg : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);

    o_intr : out std_logic -- interrupt output
  );
end interrupt_controller;

architecture interrupt_controller_rtl of interrupt_controller is
  type t_intr_state is (INTR_IDLE_S, INTR_RDA_S, INTR_CTI_S, INTR_TBEI_S, INTR_LSI_S, INTR_MSI_S);
  signal s_intr_state : t_intr_state;

  signal s_intr_thre_prev : std_logic;
  signal s_intr_lsr_prev  : std_logic;
  signal s_intr_rda_prev  : std_logic;
  signal s_intr_cti_prev  : std_logic;

  signal s_intr_thre_strb : std_logic;
  signal s_intr_lsr_strb  : std_logic;
  signal s_intr_rda_strb  : std_logic;
  signal s_intr_cti_strb  : std_logic;

  signal s_lsr_intr_active  : std_logic;
  signal s_rda_intr_active  : std_logic;
  signal s_cti_intr_active  : std_logic;
  signal s_thre_intr_active : std_logic;
  signal s_msr_intr_active  : std_logic;

begin

  -- strobe the event indicator as we want the ack to set the interrupt low even if the event is still occuring (not for msr as that is already strobed since its a
  -- change of bits in reg event) doing this assumes they handle the interrupt (they are only acked by handling it anyway) bcos we wont re notify
  interrupt_event_strobe : process (clk)
  begin
    if rising_edge(clk) then
      s_intr_thre_prev <= i_transmit_hold_reg_empty;
      s_intr_lsr_prev <= i_receiver_line_status;
      s_intr_rda_prev <= i_received_data_avail;
      s_intr_cti_prev <= i_char_timeout_indic;
      s_intr_thre_strb <= '0';
      s_intr_lsr_strb <= '0';
      s_intr_rda_strb <= '0';
      s_intr_cti_strb <= '0';

      if s_intr_thre_prev = '0' and i_transmit_hold_reg_empty = '1' then 
        s_intr_thre_strb <= '1';
      end if;

      if s_intr_lsr_prev = '0' and i_receiver_line_status = '1' then 
        s_intr_lsr_strb <= '1';
      end if;

      if s_intr_rda_prev = '0' and i_received_data_avail = '1' then 
        s_intr_rda_strb <= '1';
      end if;

      if s_intr_cti_prev = '0' and i_char_timeout_indic = '1' then 
        s_intr_cti_strb <= '1';
      end if;
    end if;
  end process;

  -- logic to handle if an itnerrupt becomes actrive or not, will only go down if acked
  interrupt_logic_control : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        s_msr_intr_active <= '0';
        s_lsr_intr_active <= '0';
        s_cti_intr_active <= '0';
        s_thre_intr_active <= '0';
        s_rda_intr_active <= '0';
      else
        if i_modem_status_intr = '1' and i_interrupt_en_reg(C_IER_EDSSI_BIT) = '1' then
          s_msr_intr_active <= '1';
        elsif s_msr_intr_active = '1' and i_ack_modem_intr = '1' then
          s_msr_intr_active <= '0';
        end if;

        if s_intr_lsr_strb = '1' and i_interrupt_en_reg(C_IER_ELSI_BIT) = '1' then
          s_lsr_intr_active <= '1';
        elsif s_lsr_intr_active = '1' and i_ack_line_status_intr = '1' then
          s_lsr_intr_active <= '0';
        end if;

        if s_intr_cti_strb = '1' and i_interrupt_en_reg(C_IER_ERBFI_BIT) = '1' then
          s_cti_intr_active <= '1';
        elsif s_cti_intr_active = '1' and i_ack_rda_intr = '1' then
          s_cti_intr_active <= '0';
        end if;

        if s_intr_rda_strb = '1' and i_interrupt_en_reg(C_IER_ERBFI_BIT) = '1' then
          s_rda_intr_active <= '1';
        elsif s_rda_intr_active = '1' and i_ack_rda_intr = '1' then
          s_rda_intr_active <= '0';
        end if;

        if s_intr_thre_strb = '1' and i_interrupt_en_reg(C_IER_ETBEI_BIT) = '1' then
          s_thre_intr_active <= '1';
        elsif s_thre_intr_active = '1' and i_ack_transmit_intr = '1' then
          s_thre_intr_active <= '0';
        end if;
      end if;
    end if;
  end process;

  -- state machine for interrupts
  -- ordering of if statements to give precedence to higher priority
  -- if an intr itself is no longer active goes down to next highest priority
  interrupt_state_control : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        s_intr_state <= INTR_IDLE_S;
      else
        case s_intr_state is
          when INTR_IDLE_S =>
            if s_lsr_intr_active = '1' then
              s_intr_state <= INTR_LSI_S;
            elsif s_rda_intr_active = '1' then
              s_intr_state <= INTR_RDA_S;
            elsif s_cti_intr_active = '1' then
              s_intr_state <= INTR_CTI_S;
            elsif s_thre_intr_active = '1' then
              s_intr_state <= INTR_TBEI_S;
            elsif s_msr_intr_active = '1' then
              s_intr_state <= INTR_MSI_S;
            else
              s_intr_state <= INTR_IDLE_S;
            end if;
          when INTR_LSI_S =>
            if s_lsr_intr_active = '1' then
              s_intr_state <= INTR_LSI_S;
            elsif s_rda_intr_active = '1' then
              s_intr_state <= INTR_RDA_S;
            elsif s_cti_intr_active = '1' then
              s_intr_state <= INTR_CTI_S;
            elsif s_thre_intr_active = '1' then
              s_intr_state <= INTR_TBEI_S;
            elsif s_msr_intr_active = '1' then
              s_intr_state <= INTR_MSI_S;
            else
              s_intr_state <= INTR_IDLE_S;
            end if;
          when INTR_RDA_S =>
            if s_lsr_intr_active = '1' then
              s_intr_state <= INTR_LSI_S;
            elsif s_rda_intr_active = '1' then
              s_intr_state <= INTR_RDA_S;
            elsif s_cti_intr_active = '1' then
              s_intr_state <= INTR_CTI_S;
            elsif s_thre_intr_active = '1' then
              s_intr_state <= INTR_TBEI_S;
            elsif s_msr_intr_active = '1' then
              s_intr_state <= INTR_MSI_S;
            else
              s_intr_state <= INTR_IDLE_S;
            end if;
          when INTR_CTI_S =>
            if s_lsr_intr_active = '1' then
              s_intr_state <= INTR_LSI_S;
            elsif s_rda_intr_active = '1' then
              s_intr_state <= INTR_RDA_S;
            elsif s_cti_intr_active = '1' then
              s_intr_state <= INTR_CTI_S;
            elsif s_thre_intr_active = '1' then
              s_intr_state <= INTR_TBEI_S;
            elsif s_msr_intr_active = '1' then
              s_intr_state <= INTR_MSI_S;
            else
              s_intr_state <= INTR_IDLE_S;
            end if;
          when INTR_TBEI_S =>
            if s_lsr_intr_active = '1' then
              s_intr_state <= INTR_LSI_S;
            elsif s_rda_intr_active = '1' then
              s_intr_state <= INTR_RDA_S;
            elsif s_cti_intr_active = '1' then
              s_intr_state <= INTR_CTI_S;
            elsif s_thre_intr_active = '1' then
              s_intr_state <= INTR_TBEI_S;
            elsif s_msr_intr_active = '1' then
              s_intr_state <= INTR_MSI_S;
            else
              s_intr_state <= INTR_IDLE_S;
            end if;
          when INTR_MSI_S =>
            if s_lsr_intr_active = '1' then
              s_intr_state <= INTR_LSI_S;
            elsif s_rda_intr_active = '1' then
              s_intr_state <= INTR_RDA_S;
            elsif s_cti_intr_active = '1' then
              s_intr_state <= INTR_CTI_S;
            elsif s_thre_intr_active = '1' then
              s_intr_state <= INTR_TBEI_S;
            elsif s_msr_intr_active = '1' then
              s_intr_state <= INTR_MSI_S;
            else
              s_intr_state <= INTR_IDLE_S;
            end if;
          when others =>
            s_intr_state <= INTR_IDLE_S;
        end case;
      end if;
    end if;
  end process;

  -- interrupt identification register populating based on state of intr
  interrupt_ident_control : process (s_intr_state)
  begin
    -- constant values
    o_interrupt_ident_reg(C_IIR_ZERO_BIT2 downto C_IIR_ZERO_BIT1)     <= "00";
    o_interrupt_ident_reg(C_IIR_FIFOEN_BIT2 downto C_IIR_FIFOEN_BIT1) <= "11";

    case s_intr_state is
      when INTR_IDLE_S =>
        o_intr                                                     <= '0';
        o_interrupt_ident_reg(C_IIR_ID_2BIT downto C_IIR_INTR_BIT) <= "0001";
      when INTR_RDA_S =>
        o_intr                                                     <= '1';
        o_interrupt_ident_reg(C_IIR_ID_2BIT downto C_IIR_INTR_BIT) <= "0100";
      when INTR_CTI_S =>
        o_intr                                                     <= '1';
        o_interrupt_ident_reg(C_IIR_ID_2BIT downto C_IIR_INTR_BIT) <= "1100";
      when INTR_TBEI_S =>
        o_intr                                                     <= '1';
        o_interrupt_ident_reg(C_IIR_ID_2BIT downto C_IIR_INTR_BIT) <= "0010";
      when INTR_LSI_S =>
        o_intr                                                     <= '1';
        o_interrupt_ident_reg(C_IIR_ID_2BIT downto C_IIR_INTR_BIT) <= "0110";
      when INTR_MSI_S =>
        o_intr                                                     <= '1';
        o_interrupt_ident_reg(C_IIR_ID_2BIT downto C_IIR_INTR_BIT) <= "0000";
      when others =>
        o_intr                                                     <= '0';
        o_interrupt_ident_reg(C_IIR_ID_2BIT downto C_IIR_INTR_BIT) <= "0001";
    end case;
  end process;

end interrupt_controller_rtl;
