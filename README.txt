Simon Fraser University
ENSC 252 - Fundamentals of Digital Logic and Design

Group # : 40
Members:
  Vijeta Dhalla, #301644330
  Arianna Suen, #301647461


Project Title: ReactionTimer
Top-Level Entity: ReactionTimer.vhd
Quartus Version: 25.1 Lite Edition
Board/Device: Intel Cyclone V SoC FPGA Device 5CSXFC6D6F31C6


Build + Simulation Steps:
Open the project folder Group40_ReactionTimer/Quartus and download "ReactionTimer.qpf". Then enter the source folder and download all .vhd files. 
Open Quartus II and create a new project with all of the .vhd files, and set ReactionTimer.vhd as the top-level entity. 

Control/Display Mapping:

  SW(2) = "HARD" difficulty
  SW(1) = "MEDIUM" difficulty
  SW(0) = "EASY" difficulty

  KEY(0) = confirm / ready / next stage
  KEY(1) = stop
  KEY(2) = soft reset / clear
  KEY(3) = hard reset

  LEDR[9..0] = cycles from LEDR(9) - LEDR(0) during player turn
  HEX[5..0] = displays current game state / event / target / speed


File for Each Required Result:
See Group40_ReactionTimer/results for pictures of ModelSim waveforms for each testbench. 

Known Limitations (if any) :
None. 
        

                   
