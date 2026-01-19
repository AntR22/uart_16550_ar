# Simulating the UART_16550

## Requirements
 - Cocotb 2.0 (Tested with this version and unsure if earlier versions work)
Install Cocotb 2.0 from [Link to Cocotb installation page](https://docs.cocotb.org/en/stable/install.html)
 - Python 3.6.2+
 - GNU Make 3+
 - modelsim

### Set-up if using BMD environment
```bash
cd <the sim folder>
python -m venv .venv310
source .venv310/Scripts/activate
pip install "cocotb~=2.0" importlib
export PYTHONHOME=/c/Apps/WPy64-310111/python-3.10.11.amd64
export PYTHONPATH=`pwd`/.venv310/Lib/site-packages/
```

### Environment Variables Required

 - Append path to folder containing python.exe. Example: 
```bash
export PATH=/c/Apps/WPy64-310111/python-3.10.11.amd64:$PATH
```
 - Append path to folder containing vish.exe and questasim.exe (same download location). Example: 
```bash
export PATH=/c/Apps/Microchip/Libero_SoC_v2024.1/QuestaSim/win64/:$PATH
```
 - Append path to python scripts folder. Example:
```bash
export PATH=/c/Apps/WPy64-310111/python-3.10.11.amd64/Scripts/:$PATH
```
 - Export python home as python install root dir and python path. Example:
```bash
export PYTHONHOME=/c/Apps/WPy64-310111/python-3.10.11.amd64
```

### Running the Sim

From <project_folder>/src/sim

For CMD line output only
```bash
make
```

For GUI
```bash
WAVES=1 GUI=1 make
```

