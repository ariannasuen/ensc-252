# Verification plan (expected results, not measured results)

Use this as a report checklist. Record the observed output, pass/fail and
cursor delta only after running the simulator. All filenames below are
relative to results/. Export separate zoomed windows from a single run
where useful. The listed assertions are draft checks; items marked manual
require additional evidence.

| Bench | Conditions / expected result | PNG filenames / cursor placement |
|---|---|---|
| SyncReset | No press at power-up -> reset 1; press asserts before next edge, release falls on second edge, bounce restarts release | sim_SyncReset_press_release.png (raw edge to reset; release to second edge); sim_SyncReset_bounce.png (bounce to release) |
| SyncInput | Both polarities, 4 release cycles; 3 sampled edges to pulse, width 20 ns, no repeat on hold/bounce, ignored short release, reset held press requires release | sim_SyncInput_clean_press.png (raw to pulse and width); sim_SyncInput_bounce_hold.png; sim_SyncInput_rearm_reset.png; sim_SyncInput_clock_edge.png |
| SelectSpeed | All 8 codes, stable 4 cycles; one-hot valid only, valid latch stays fixed when switches change; transient code suppressed; reset Easy | sim_SelectSpeed_codes.png; sim_SelectSpeed_latch.png; sim_SelectSpeed_transient.png (switch edge to valid) |
| ClockSpeed | N=6, bit 3/2/1 -> recurring 16/8/4 clocks, fallback Medium; local tick width 20 ns; disable/reset clears count. First full interval is expected to FAIL current design | sim_ClockSpeed_intervals.png (two consecutive tick edges); sim_ClockSpeed_restart.png (enable to first tick); sim_ClockSpeed_invalid_reset.png |
| HoldDisplay | 5 cycles = 100ns; 20ns done pulse, repeated interval; disable/clear/reset clears count | sim_HoldDisplay_intervals.png (enable to done, done to done); sim_HoldDisplay_clear_reset.png |
| TargetLFSR | xACE1, two identical 1000-latch streams; digits 0..9 and hold between latches; sample 65535-advance reference period. All-ones bad seed fails recovery; all-zero is legal in XNOR | sim_TargetLFSR_replay.png; sim_TargetLFSR_latch.png; sim_TargetLFSR_period.png; sim_TargetLFSR_fault.png (manual force, see below) |
| NumberCycle | Load 0..9, disabled hold, 21 increments, wrap 9->0, reset > load > stop > tick | sim_NumberCycle_load_wrap.png; sim_NumberCycle_priority.png (same edge) |
| CaptureResult | Two instances; first capture only, clear/reset wins and independent player records | sim_CaptureResult_capture.png; sim_CaptureResult_independent_clear.png |
| CompareScore | 1000 combinations + named cases, abs errors, exactly one winner/tie, disabled zero | sim_CompareScore_named_cases.png; sim_CompareScore_exhaustive.png |
| SegDecoder | All 32 code inputs, documented active-low outputs, unused blank. M unassigned | sim_SegDecoder_sweep.png |
| MainFSM | Ten legal states, reset from all, invalid confirm, hold timing controls, soft reset priorities, stop strobes and new round; P1-only clear expected failure | sim_MainFSM_full_walk.png; sim_MainFSM_invalid.png; sim_MainFSM_soft_reset.png; sim_MainFSM_hard_reset.png; sim_MainFSM_priority.png; sim_MainFSM_illegal.png (manual fault injection) |
| DisplayLogic | Speed prompt, invalid, all speed messages, target, ready/run/GOT both players, all 10 chase LEDs and final outcomes. Missing LED behavior expected failure | sim_DisplayLogic_speed.png; sim_DisplayLogic_player_screens.png; sim_DisplayLogic_leds.png; sim_DisplayLogic_final.png |
| ReactionTimer | Three games: Easy P1, Medium P2, Hard tie; target and start shared; wrap, timing, new round, repeatable reset | sim_ReactionTimer_easy_p1.png; sim_ReactionTimer_medium_p2.png; sim_ReactionTimer_hard_tie.png; sim_ReactionTimer_new_round.png; sim_ReactionTimer_reseed.png |
| ResetTop | Soft P1/P2 run/result, setup/final ignored, hard reset phases; verify opponent result preserved | sim_ResetTop_p1_soft.png; sim_ResetTop_p2_soft.png; sim_ResetTop_setup_final.png; sim_ResetTop_hard.png |
| InputTop | Invalid codes, held confirm/stop/soft/hard, bounce, mid-game switches, stop/tick and simultaneous reset events | sim_InputTop_invalid.png; sim_InputTop_held.png; sim_InputTop_bounce.png; sim_InputTop_stop_tick.png; sim_InputTop_priority.png |
| TopDebounce | 50MHz, real bit indices, real hold/release; raw edge to P1valid and GOT; speed-up factors | sim_TopDebounce_easy.png; sim_TopDebounce_medium.png; sim_TopDebounce_hard.png; sim_TopDebounce_hold.png; sim_TopDebounce_stop_latency.png; sim_TopDebounce_release.png |

## Manual verification and remaining coverage

1. LFSR fault injection: run tb_TargetLFSR with internal signals visible.
   After reset is low and latch_en low, deposit xFFFF into dut/lfsr
   using the simulator GUI or `force -deposit` (syntax varies by version).
   On the next rising edge it should reload the configured seed. Also
   deposit x0000 and observe it naturally advances to x0001; it is NOT
   a lockup for the XNOR implementation. Check actual internal register
   never equals xFFFF over a normal 65,535-advance period. Do this as a
   separate run because fault injection invalidates the reference stream.
2. Illegal FSM state: RTL enum has only legal values. A safe-state
   recovery test requires the actual synthesized encoding or an explicit
   fault injection hook designed by the group. Force an unused encoded
   value in the mapped model and verify recovery next clock. Do not
   force a legal enum value and describe it as illegal.
3. For each top test, inspect statecode, targetsig, speedlatched,
   startdigit, P1sig/P2sig, P1valid/P2valid, P1clear/P2clear and compare.
   Check no round data changes between the latch pulse and completion;
   P1valid and P1sig remain during P2 restart; new round clears both
   valid flags and winner flags, then a later confirm pulses roundlatch.
   Check both players start with identical digit; final state remains
   until confirm/hard reset. Verify all reset releases use two clock
   edges. Check held buttons do not produce additional pulses.
4. For Stop coincident with sequencetick, align cursors on rising clock
   and see stoppulse = 1 and sequencetick = 1 before the edge; verify
   digit and P1sig match the preceding LED. Raw Stop to P1valid should
   be four sampled rising edges (two sync FFs, pulse generation, capture),
   or about 60–80 ns depending on raw edge phase. Raw Stop to visible GOT
   adds one edge. If this differs, measure and document the actual result.
5. For real timing, cursor two recurring ticks; actual bit indices 24,
   23, 22 imply 671.088640, 335.544320, 167.772160 ms. First tick after
   enable is half that interval in current RTL. Cursor holdenable to
   holdend (75,000,000 counting clocks), and raw release through FF2
   to rearm at 500,000 stable release clocks (10 ms). For the full run,
   use targeted log windows to limit large WLF files. No evidence here
   has been generated or verified by a simulator.
