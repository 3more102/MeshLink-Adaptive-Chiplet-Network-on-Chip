`timescale 1ns/1ps
module tb_router_stall;
  logic clk=0, rst_n=0;
  always #5 clk=~clk;
  logic [4:0] in_valid, in_ready, out_valid, out_ready;
  logic [4:0][31:0] in_data, out_data;
  localparam logic [31:0] OLDER=32'h2100_0088, LATER=32'h2100_0003,
                          NORTH=32'h1200_000A, STREAM=32'h2100_0089;
  mesh_router #(.X(1), .Y(1)) dut (.*);

  initial begin
    in_valid='0;
    in_data='0;
    out_ready='0;
    repeat (2) @(negedge clk);
    rst_n=1;
    in_valid[4]=1;
    in_data[4]=OLDER;
    #1;
    if (!out_valid[2] || out_data[2] !== OLDER || in_ready != '0)
      $fatal(1, "first offer was not stalled properly");

    @(negedge clk);
    // Port 0 is first in the initial round-robin order, but port 4
    // already promised its flit to the stalled east output.
    in_valid[0]=1;
    in_data[0]=LATER;
    in_valid[2]=1;
    in_data[2]=NORTH;
    out_ready[1]=1;
    #1;
    if (!out_valid[2] || out_data[2] !== OLDER)
      $fatal(1, "east output changed payload while stalled");
    if (!out_valid[1] || out_data[1] !== NORTH || in_ready !== 5'b00100)
      $fatal(1, "independent north transfer was blocked or east consumed early");

    @(negedge clk);
    in_valid[2]=0;
    #1;
    if (!out_valid[2] || out_data[2] !== OLDER || in_ready != '0)
      $fatal(1, "east output did not hold through a second blocked cycle");

    @(negedge clk);
    out_ready[2]=1;
    #1;
    if (!out_valid[2] || out_data[2] !== OLDER || in_ready !== 5'b10000)
      $fatal(1, "east output did not accept the promised flit first");

    @(negedge clk);
    in_data[4]=STREAM;
    #1;
    if (!out_valid[2] || out_data[2] !== LATER || in_ready !== 5'b00001)
      $fatal(1, "round robin skipped port 0 after accepting its older peer");

    @(negedge clk);
    in_valid[0]=0;
    #1;
    if (!out_valid[2] || out_data[2] !== STREAM || in_ready !== 5'b10000)
      $fatal(1, "streaming contender lost a flit after lock release");

    @(negedge clk);
    in_valid[4]=0;
    #1;
    if (out_valid != '0 || in_ready != '0)
      $fatal(1, "unexpected extra transfer");
    $display("PASS: stable stalled payload, independent port, ordered drain");
    $finish;
  end
endmodule
