Simon Fraser University
ENSC 252 - Fundamentals of Digital Logic and Design

Group # : 40
Members:
  Vijeta Dhalla, #301644330
  Arianna Suen, #301647461


Project Title: ReactionTimer

Top-Level Entity: ReactionTimer.vhd

Quartus Version: 25.1 Lite Edition
Board/Device: Intel Cyclone V SoC FPGA Device


Build + Simulation Steps:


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

Known Limitations (if any) :


Folder Map:

  Group40_ReactionTimer.zip
    Group40_ReactionTimer/
      Group40_report.pdf
      README.txt
      Group40_demo.mp4
      Quartus/
        ReactionTimer.qpf
        ReactionTimer/qsf
        ReactionTimer.sdc
        (13) source/
          CaptureResult.vhd
          ClockSpeed.vhd
          CompareScore.vhd
          DisplayLogic.vhd
          HoldDisplay.vhd
          MainFSM.vhd
          NumberCycle.vhd
          ReactionTimer.vhd
          SegDecoder.vhd
          SelectSpeed.vhd
          SyncInput.vhd
          SyncReset.vhd
          TargetLFSR.vhd
        (16) testbenches/
          tb_SyncReset.vhd
          tb_SyncInput.vhd
          tb_SelectSpeed.vhd
          tb_ClockSpeed.vhd
          tb_HoldDisplay.vhd
          tb_TargetLFSR.vhd
          tb_NumberCycle.vhd
          tb_CaptureResult.vhd
          tb_CompareScore.vhd
          tb_SegDecoder.vhd
          tb_MainFSM.vhd
          tb_DisplayLogic.vhd
          tb_ReactionTimer.vhd
          tb_ResetTop.vhd
          tb_InputTop.vhd
          tb_DebounceTop.vhd
    results /
      sim_SyncReset_press_release.png (raw edge to reset; release to second edge); 
      sim_SyncReset_bounce.png (bounce to release) |
      
      sim_SyncInput_clean_press.png (raw to pulse and width); 
      sim_SyncInput_bounce_hold.png; 
      sim_SyncInput_rearm_reset.png; 
      sim_SyncInput_clock_edge.png 
      
      sim_SelectSpeed_codes.png; 
      sim_SelectSpeed_latch.png; 
      sim_SelectSpeed_transient.png
      
      sim_ClockSpeed_intervals.png (two consecutive tick edges); 
      sim_ClockSpeed_restart.png (enable to first tick); 
      sim_ClockSpeed_invalid_reset.png |
      
      sim_HoldDisplay_intervals.png (enable to done, done to done); 
      sim_HoldDisplay_clear_reset.png |
      
      sim_TargetLFSR_replay.png; 
      sim_TargetLFSR_latch.png; 
      sim_TargetLFSR_period.png; s
      im_TargetLFSR_fault.png (manual force, see below) |
      
      sim_NumberCycle_load_wrap.png; 
      sim_NumberCycle_priority.png (same edge) |
      
      sim_CaptureResult_capture.png; 
      sim_CaptureResult_independent_clear.png |
      
      sim_CompareScore_named_cases.png; 
      sim_CompareScore_exhaustive.png |
      
      sim_SegDecoder_sweep.png |
      
      sim_MainFSM_full_walk.png; 
      sim_MainFSM_invalid.png; 
      sim_MainFSM_soft_reset.png; 
      sim_MainFSM_hard_reset.png; 
      sim_MainFSM_priority.png; 
      sim_MainFSM_illegal.png (manual fault injection) |
      
      sim_DisplayLogic_speed.png; 
      sim_DisplayLogic_player_screens.png; 
      sim_DisplayLogic_leds.png; 
      sim_DisplayLogic_final.png |
      
      sim_ReactionTimer_easy_p1.png; 
      sim_ReactionTimer_medium_p2.png; 
      sim_ReactionTimer_hard_tie.png; 
      sim_ReactionTimer_new_round.png; 
      sim_ReactionTimer_reseed.png |
      
      sim_ResetTop_p1_soft.png; 
      sim_ResetTop_p2_soft.png; 
      sim_ResetTop_setup_final.png; 
      sim_ResetTop_hard.png |
      
      sim_InputTop_invalid.png; 
      sim_InputTop_held.png; 
      sim_InputTop_bounce.png; 
      sim_InputTop_stop_tick.png; 
      sim_InputTop_priority.png |
      
      sim_TopDebounce_easy.png; 
      sim_TopDebounce_medium.png; 
      sim_TopDebounce_hard.png; 
      sim_TopDebounce_hold.png; 
      sim_TopDebounce_stop_latency.png;
      sim_TopDebounce_release.png |
          
      
        

                   
