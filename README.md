### This project takes a wave sample (for example an audio) pass it through a low pass FIR Filter then an FFT engine before sending it back to the computer.
### The UART, FIFO, FIR Filter and FFT Engine are all made from scratch.
(Trying to convert the communication using AXI-Stream)

FFT Engine not implemented yet.
FIR Filter is basic with hardcoded coefficients (to be changed)

### A FIR Filter plot comparison of a 3.13 seconds audio. (A python script added noise to it before sending to the FPGA, to compare with the clean voice)
![comparison_plot]([comparison_plot.png](https://github.com/NizarZar/FFT-Lattice/blob/daadd134b91ffe91249e4a3d884067f1983c6361/comparison_plot.png) "Comparison plot of a clean voice, with noise and with FIR filter")

