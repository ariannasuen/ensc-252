-- File: RecationTimer.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: implements ReactionTimer top level
-- Responsibility: Vijeta Dhalla
-- Adapted material: none

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY ReactionTimer IS

	GENERIC ( EASYSPEED   : POSITIVE := 23 ; -- ~0.67 s
				 MEDIUMSPEED : POSITIVE := 22 ; -- ~0.34 s
				 HARDSPEED   : POSITIVE := 21 ; -- ~0.17 s
				 
				 DEBOUNCE    : POSITIVE :=    500_000 ; -- ~10 ms, to sync user inputs
				 HOLDCYCLES  : POSITIVE := 75_000_000 ; -- ~1.50 s, HEX display intervals
				 
				 LFSRSEED    : STD_LOGIC_VECTOR( 15 downto 0 ) := "1010110011100001" ) ;
				 
	PORT	  ( CLOCK_50 : IN  STD_LOGIC;                         -- main FPGA clock
				 KEY      : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;   -- hardrst, softrst, stop, confirm
				 SW       : IN  STD_LOGIC_VECTOR( 9 downto 0 ) ;   -- speed selection
				 LEDR     : OUT STD_LOGIC_VECTOR( 9 downto 0 ) ;   -- mod-10 counter
			    HEX0     : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   -- HEX displays
			    HEX1     : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   
			    HEX2     : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;
			    HEX3     : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;
			    HEX4     : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;
			    HEX5     : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ) ;
	
END ReactionTimer ;

ARCHITECTURE Structure OF ReactionTimer IS

	-- components -------------------------------------------------------------------------
	
		COMPONENT SyncReset IS
			GENERIC ( ACTIVELOW : BOOLEAN  := TRUE ) ; 
			PORT 	  ( clk    : IN  STD_LOGIC ;         
						 rawrst : IN  STD_LOGIC ;         
						 reset  : OUT STD_LOGIC ) ;      
		END COMPONENT ;
		
		COMPONENT SyncInput IS
			GENERIC ( ACTIVELOW      : BOOLEAN  := TRUE ;      
						 DEBOUNCECYCLES : POSITIVE := 500_000 ) ;
			PORT	  ( clk        : IN  STD_LOGIC ;      
						 reset      : IN  STD_LOGIC ;       
						 rawinput   : IN  STD_LOGIC ;      
						 cleaninput : OUT STD_LOGIC ) ;     
		END COMPONENT ;
		
		COMPONENT HoldDisplay IS
			GENERIC ( HOLDCYCLES : POSITIVE := 75_000_000 ) ; 
			PORT    ( clk     : IN  STD_LOGIC ;               
						 reset   : IN  STD_LOGIC ;               
						 clear   : IN  STD_LOGIC ;               
						 enable  : IN  STD_LOGIC ;               
						 holdend : OUT STD_LOGIC ) ;             
		END COMPONENT ;
		
		COMPONENT ClockSpeed IS
			GENERIC ( N      : INTEGER := 27 ;   
					    easy   : INTEGER := 24 ;  
					    medium : INTEGER := 23 ;  
					    hard   : INTEGER := 22 ) ; 
			PORT    ( clk         : IN  STD_LOGIC ;                    
					    reset       : IN  STD_LOGIC ;        				 
					    enable      : IN  STD_LOGIC ;                    
					    speedselect : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ; 
					    speed       : OUT STD_LOGIC ) ;
		END COMPONENT ;
		
		COMPONENT SelectSpeed IS
			GENERIC ( STABLECYCLES : POSITIVE := 500_000 ) ;             
			PORT    ( clk          : IN  STD_LOGIC ;                      
						 reset        : IN  STD_LOGIC ;                     
						 speedselect  : IN  STD_LOGIC_VECTOR( 2 downto 0 ) ; 
						 latch        : IN  STD_LOGIC ;                      
						 validspeed   : OUT STD_LOGIC ;                      
						 invalidspeed : OUT STD_LOGIC ;                      
						 syncspeed    : OUT STD_LOGIC_VECTOR( 2 downto 0 ) ;
						 speedlatch   : OUT STD_LOGIC_VECTOR( 2 downto 0 ) ) ; 
		END COMPONENT ;
				
		COMPONENT DisplayLogic IS
		    PORT ( clk           : IN  STD_LOGIC;                         
					  reset         : IN  STD_LOGIC;                         
					  activeplayer  : IN  STD_LOGIC;                         
					  speed			 : IN  STD_LOGIC_VECTOR( 2 downto 0 ) ;   
					  target        : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;
					  P1win         : IN  STD_LOGIC ;
					  P2win         : IN  STD_LOGIC ;
					  tie           : IN  STD_LOGIC ;
					  P1capture     : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ; 
					  P2capture     : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;   
					  statecode     : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;   
					  sequence      : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;   
					  P1valid       : IN STD_LOGIC ;
					  P2valid       : IN STD_LOGIC ;
					  P1score       : IN STD_LOGIC_VECTOR( 3 downto 0 ) ;
					  P2score       : IN STD_LOGIC_VECTOR( 3 downto 0 ) ;
					  invalidspeed  : IN STD_LOGIC ;
					  speedreject   : IN STD_LOGIC ;
					  disp0         : OUT STD_LOGIC_VECTOR( 6 downto  0 ) ;  
					  disp1         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   
					  disp2         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   
					  disp3         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   
					  disp4         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   
					  disp5         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   
					  ledrsig       : OUT STD_LOGIC_VECTOR( 9 downto 0 ) ) ; 
		END COMPONENT ;
		
		COMPONENT TargetLFSR IS
			GENERIC ( SEED : STD_LOGIC_VECTOR( 15 downto 0 ) := "1010110011100001" ) ;
			PORT 	  ( clk        : IN  STD_LOGIC ;                         
						 reset      : IN  STD_LOGIC ;                        
						 latch      : IN  STD_LOGIC ;                         
						 target     : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ; 
						 startdigit : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ) ;  
		END COMPONENT ;
		
		COMPONENT NumberCycle IS
			PORT ( clk        : IN  STD_LOGIC ;                       
					 reset      : IN  STD_LOGIC ;                       
					 load       : IN  STD_LOGIC ;                    
					 startdigit : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ; 
					 enable     : IN  STD_LOGIC ;                      
					 stoptick   : IN  STD_LOGIC ;                       
					 stop       : IN  STD_LOGIC ;                       
					 digit      : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ) ; 
		END COMPONENT ;
		
		COMPONENT CaptureResult IS
			PORT ( clk      : IN  STD_LOGIC ;                       
					 reset    : IN  STD_LOGIC ;                       
					 clear    : IN  STD_LOGIC ;                      
					 flag     : IN  STD_LOGIC ;							  
					 stop     : IN  STD_LOGIC ;                       
					 sequence : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ; 
					 capture  : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ; 
					 valid    : OUT STD_LOGIC ) ;                   
		END COMPONENT ;
		
		COMPONENT CompareScore IS
			PORT ( clk           : IN   STD_LOGIC ;                         
					 reset         : IN   STD_LOGIC ;                        
					 enable        : IN   STD_LOGIC ;                         
					 target        : IN   STD_LOGIC_VECTOR( 3 downto 0 ) ;
					 P1capture     : IN   STD_LOGIC_VECTOR( 3 downto 0 ) ;   
					 P2capture     : IN   STD_LOGIC_VECTOR( 3 downto 0 ) ;  
					 P1score       : OUT  STD_LOGIC_VECTOR( 3 downto 0 ) ;   
					 P2score       : OUT  STD_LOGIC_VECTOR( 3 downto 0 ) ;  
					 P1win         : OUT  STD_LOGIC ;                        
					 P2win         : OUT  STD_LOGIC ;                        
					 tie           : OUT  STD_LOGIC ) ;                      
		END COMPONENT ;
		
		COMPONENT MainFSM IS
			PORT ( clk     : IN  STD_LOGIC ;                 
					 reset   : IN  STD_LOGIC ;                   
					 clear   : IN  STD_LOGIC ;                   
					 stop    : IN  STD_LOGIC ;                   
					 confirm : IN  STD_LOGIC ;                   
					 validspeed   : IN  STD_LOGIC ;              
					 invalidspeed : OUT STD_LOGIC ;              
					 holdend      : IN  STD_LOGIC ;              
					 holdenable   : OUT STD_LOGIC ;             
					 holdclear    : OUT STD_LOGIC ;              
					 latch        : OUT STD_LOGIC ;                
					 sequenceload : OUT STD_LOGIC ;              
					 sequencerun  : OUT STD_LOGIC ;               
					 P1stop  : OUT STD_LOGIC ;                    
					 P2stop  : OUT STD_LOGIC ;                 
					 P1clear : OUT STD_LOGIC ;                    
					 P2clear : OUT STD_LOGIC ;                    
					 comparee: OUT STD_LOGIC ;                   
					 statecode    : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ;
					 activeplayer : OUT STD_LOGIC 	) ;                
		END COMPONENT ;
	
	-- signals ----------------------------------------------------------------------------
	
		SIGNAL resetsig   : STD_LOGIC ;
		SIGNAL clearpulse   : STD_LOGIC ;
		SIGNAL stoppulse    : STD_LOGIC ;
		SIGNAL confirmpulse : STD_LOGIC ;
		
		SIGNAL validspeed   : STD_LOGIC ;
		SIGNAL invalidspeed : STD_LOGIC ;
		SIGNAL speedreject  : STD_LOGIC ;
		SIGNAL roundlatch   : STD_LOGIC ;
		SIGNAL speedsig     : STD_LOGIC_VECTOR( 2 downto 0 ) ;
		SIGNAL speedlatched : STD_LOGIC_VECTOR( 2 downto 0 ) ;
		
		SIGNAL holdenable : STD_LOGIC ;
		SIGNAL holdclear  : STD_LOGIC ;
		SIGNAL holdend    : STD_LOGIC ;
		
		SIGNAL preclock     : STD_LOGIC ; -- prescaler clock
		SIGNAL preclockprev : STD_LOGIC ;
		SIGNAL sequencetick : STD_LOGIC ;
		SIGNAL sequenceload : STD_LOGIC ;
		SIGNAL sequencerun  : STD_LOGIC ;
		SIGNAL sequencehold : STD_LOGIC ;
		SIGNAL targetsig  : STD_LOGIC_VECTOR( 3 downto 0 ) ;
		SIGNAL startdigit : STD_LOGIC_VECTOR( 3 downto 0 ) ;
		SIGNAL digit      : STD_LOGIC_VECTOR( 3 downto 0 ) ;
		
		SIGNAL P1stop  : STD_LOGIC ;
		SIGNAL P2stop  : STD_LOGIC ;
		SIGNAL P1clear : STD_LOGIC ;
		SIGNAL P2clear : STD_LOGIC ;
		SIGNAL P1sig   : STD_LOGIC_VECTOR( 3 downto 0 ) ;
		SIGNAL P2sig   : STD_LOGIC_VECTOR( 3 downto 0 ) ;
		SIGNAL P1score : STD_LOGIC_VECTOR( 3 downto 0 ) ;
		SIGNAL P2score : STD_LOGIC_VECTOR( 3 downto 0 ) ;
		SIGNAL P1valid : STD_LOGIC ;
		SIGNAL P2valid : STD_LOGIC ;
		SIGNAL P1win   : STD_LOGIC ;
		SIGNAL P2win   : STD_LOGIC ;
		SIGNAL tie     : STD_LOGIC ;
		SIGNAL compare : STD_LOGIC ;
		
		SIGNAL statecode    : STD_LOGIC_VECTOR( 3 downto 0 ) ;
		SIGNAL activeplayer : STD_LOGIC ;
	
	BEGIN

		urst : SyncReset GENERIC MAP ( ACTIVELOW => TRUE )  
							  PORT MAP	  ( clk       => CLOCK_50 ,         
												 rawrst    => KEY(3) ,       
												 reset     => resetsig ) ;  
												 
		uclr : SyncInput GENERIC MAP ( ACTIVELOW      => TRUE ,
												 DEBOUNCECYCLES => DEBOUNCE ) 
							  PORT MAP    ( clk        => CLOCK_50 ,
												 reset      => resetsig ,
												 rawinput   => KEY(2) ,
												 cleaninput => clearpulse ) ;
												 
		ustp : SyncInput GENERIC MAP ( ACTIVELOW      => TRUE ,
												 DEBOUNCECYCLES => DEBOUNCE ) 
							  PORT MAP    ( clk        => CLOCK_50 ,
												 reset      => resetsig ,
												 rawinput   => KEY(1) ,
												 cleaninput => stoppulse ) ;
												 
		ucfm : SyncInput GENERIC MAP ( ACTIVELOW      => TRUE ,
												 DEBOUNCECYCLES => DEBOUNCE ) 
							  PORT MAP    ( clk        => CLOCK_50 ,
												 reset      => resetsig ,
												 rawinput   => KEY(0) ,
												 cleaninput => confirmpulse ) ;

		HD : HoldDisplay GENERIC MAP ( HOLDCYCLES => HOLDCYCLES ) 
							  PORT MAP    ( clk     => CLOCK_50 ,
												 reset   => resetsig ,
												 clear   => holdclear ,
												 enable  => holdenable ,
												 holdend => holdend );
	
		CS : ClockSpeed GENERIC MAP ( N      => 27 ,
											   easy   => EASYSPEED ,
												medium => MEDIUMSPEED ,
												hard   => HARDSPEED )
							 PORT MAP    ( clk         => CLOCK_50 ,
												reset       => resetsig ,
												enable      => sequencerun ,
												speedselect => speedlatched ,
												speed       => preclock ) ;
	
		SS : SelectSpeed GENERIC MAP ( STABLECYCLES => DEBOUNCE ) 
							  PORT MAP    ( clk          => CLOCK_50 ,
												 reset        => resetsig ,
												 speedselect  => SW(2 DOWNTO 0) ,
												 latch        =>  roundlatch ,
										 		 validspeed   => validspeed ,
												 invalidspeed => invalidspeed ,
												 syncspeed    => speedsig ,
												 speedlatch   => speedlatched ) ;

	-- missing ports
		DL : DisplayLogic PORT MAP ( clk          => CLOCK_50 ,
											  reset        => resetsig ,
											  activeplayer => activeplayer ,
											  speed => speedlatched ,
											  target	 	   => targetsig ,
											  P1win        => P1win ,
											  P2win        => P2win ,
											  tie          => tie ,
											  P1capture    => P1sig ,
											  P2capture    => P2sig ,
											  statecode    => statecode ,
											  sequence     => digit ,
											  P1valid      => P1valid,
										 	  P2valid      => P2valid,
											  P1score      => P1score,
											  P2score      => P2score,
											  invalidspeed => invalidspeed,
											  speedreject  => speedreject,
											  disp0 => HEX0 ,
										     disp1 => HEX1 ,
											  disp2 => HEX2 ,
											  disp3 => HEX3 ,
											  disp4 => HEX4 ,
											  disp5 => HEX5 ,
											  ledrsig 	   => LEDR ) ;				
														
		ulfsr : TargetLFSR GENERIC MAP ( SEED => LFSRSEED ) 
								 PORT MAP    ( clk        => CLOCK_50 ,
													reset      => resetsig ,
													latch      => roundlatch ,
													target     => targetsig ,
													startdigit => startdigit ) ;
													
		NC : NumberCycle PORT MAP ( clk        => CLOCK_50 ,
											 reset      => resetsig ,
											 load       => sequenceload ,
											 startdigit => startdigit ,
											 enable     => sequencerun ,
											 stoptick   => sequencetick ,
											 stop       => stoppulse ,
											 digit      => digit ) ;
													
		CR1 : CaptureResult PORT MAP ( clk      => CLOCK_50 ,
												 reset    => resetsig ,
												 clear    => P1clear ,
												 flag     => P1stop ,
												 stop     => stoppulse ,
												 sequence => digit ,
												 capture  => P1sig ,
												 valid    => P1valid) ;

		CR2 : CaptureResult PORT MAP ( clk      => CLOCK_50 ,
												 reset    => resetsig ,
												 clear    => P2clear ,
												 flag     => P2stop ,
												 stop     => stoppulse ,
												 sequence => digit ,
												 capture  => P2sig ,
												 valid    => P2valid) ;											 										 
													 
		ucomp : CompareScore PORT MAP ( clk       => CLOCK_50 ,
												  reset     => resetsig ,
												  enable    => compare ,
												  target    => targetsig ,
												  P1capture => P1sig ,
												  P2capture => P2sig ,
												  P1score   => P1score ,
												  P2score   => P2score, 
												  P1win     => P1win ,
												  P2win     => P2win ,
												  tie       => tie ) ;
												  
		ufsm : MainFSM PORT MAP ( clk          => CLOCK_50 ,
										  reset        => resetsig ,
										  clear        => clearpulse ,
										  stop         => stoppulse ,
										  confirm      => confirmpulse ,
										  validspeed   => validspeed ,
										  invalidspeed => speedreject ,
										  holdend      => holdend ,
										  holdenable   => holdenable ,
										  holdclear    => holdclear ,
										  latch        => roundlatch ,
										  sequenceload => sequenceload ,
										  sequencerun  => sequencerun ,
										  P1stop       => P1stop ,
										  P2stop       => P2stop ,
										  P1clear      => P1clear ,
										  P2clear      => P2clear ,
										  comparee     => compare ,
										  statecode    => statecode ,
										  activeplayer => activeplayer ) ;
			
		PROCESS (CLOCK_50)
		 BEGIN
			  IF rising_edge(CLOCK_50) THEN
					IF resetsig = '1' OR sequencerun = '0' THEN
						 preclockprev <= '0';
					ELSE
						 preclockprev <= preclock;
					END IF;
			  END IF;
		 END PROCESS;
	 
    sequencetick <= preclock AND NOT preclockprev AND sequencerun;
    sequencehold <= P1stop OR P2stop;
	
END Structure ;
