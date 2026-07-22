`timescale 1ns/1ps

module LFSR_tb ;


// Parameters 

parameter DATA_WD      = 8   ;
parameter Pos_Clock_Edge = 50 ;   // 10 MHz -> 50ns 
parameter Test_Cases   = 10  ;

// DUT Signals 

reg                          CLK_tb  ;
reg                          RST_tb  ;
reg                          ACTIVE_tb ;
reg                          DATA_tb   ;
wire                         CRC_tb    ;
wire                         Valid_tb  ;

// Clock Generator  


always #(Pos_Clock_Edge) CLK_tb = ~CLK_tb ; //+ve edge at 50, 150, 250, 350 ns


// DUT Instantiation 


LFSR DUT
(
 .CLK    (CLK_tb),
 .RST    (RST_tb),
 .ACTIVE (ACTIVE_tb),
 .DATA   (DATA_tb),
 .CRC    (CRC_tb),
 .Valid  (Valid_tb)
) ;


//Loops Variables 

integer                      Operation ;

// Memories 

reg    [7:0]   Test_Data   [9:0] ;
reg    [7:0]   Expec_Outs  [9:0] ;

// initial block 

initial
 begin
  $dumpfile("LFSR_DUMP.vcd") ;
  $dumpvars ;

  // Read Input Files
  $readmemh("DATA_h.txt", Test_Data) ;
  $readmemh("Expec_Out_h.txt", Expec_Outs) ;

  // initialization
  initialize() ;

  // Test Cases
  for (Operation=0; Operation<10; Operation=Operation+1)
   begin
    reset() ;                                            // reload SEED (8'hD8)
    send_byte(Test_Data[Operation]) ;                     // shift the data byte in
    check_crc(Expec_Outs[Operation], Operation) ;         // capture & check CRC
   end

  #(Pos_Clock_Edge*5)
  $stop;

 end

//TASKS---------------------------- 
// Signals Initialization 

task initialize ;
 begin
  CLK_tb  = 1'b0 ;
  RST_tb  = 1'b1 ;
  ACTIVE_tb = 1'b0 ;
  DATA_tb   = 1'b0 ;
 end
endtask

// RESET 
// RST is asynchronous, active LOW -> reloads SEED = 8'hD8

task reset ;
 begin
  RST_tb = 1'b0 ; //RST is ON
  #(Pos_Clock_Edge*4) ; //200 ns
  RST_tb = 1'b1 ; //RST is OFF
  #(Pos_Clock_Edge*2) ; //250 ns
 end
endtask

// Send one data byte 
// ACTIVE is asserted, data bits are driven LSB first

task send_byte ;
 input  [7:0]   byte_in ;
 integer b ;

 begin
  ACTIVE_tb = 1'b1 ;
  for (b=0; b<8; b=b+1)
   begin
    DATA_tb = byte_in[b] ;         // LSB first
    @(posedge CLK_tb) ;
   end
  ACTIVE_tb = 1'b0 ;
  DATA_tb   = 1'b0 ;
 end
endtask

//Capture & Check CRC 
// CRC bits come out R7 (MSB) first ... R0 (LSB) last, Valid high
// for the full 8-cycle window

task check_crc ;
 input  [7:0]   expec_out ;
 input  integer  Oper_Num  ;

 integer k ;
 reg    [7:0]   gener_out ;

 begin
  @(posedge Valid_tb) ;
  gener_out = {7'b0, CRC_tb} ;               // 1st bit received = R7 (MSB)
  for (k=0; k<8; k=k+1)
   begin
    @(posedge CLK_tb) ;
    gener_out = {gener_out[6:0], CRC_tb} ;
   end
   
  if (gener_out == expec_out)
   begin
    $display("Test Case %0d PASSED : Data = %h, Expected CRC = %h, Got = %h",
              Oper_Num, Test_Data[Oper_Num], expec_out, gener_out) ;
   end
  else
   begin
    $display("Test Case %0d FAILED : Data = %h, Expected CRC = %h, Got = %h",
              Oper_Num, Test_Data[Oper_Num], expec_out, gener_out) ;
   end
 end
endtask




endmodule