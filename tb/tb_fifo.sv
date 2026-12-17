module tb_fifo;
 logic clk=0,rst_n=0,s_valid=0,m_ready=0;
 always #5 clk=~clk;
 logic s_ready,m_valid;
 logic [15:0] s_data=0,m_data;
 logic [2:0] occupancy;
 mesh_fifo #(.W(16),.DEPTH(4)) dut(.*);
 initial begin
   repeat(3) @(negedge clk);rst_n=1;
   // Fill all four entries while output stalled.
   for (int i=0;i<4;i++) begin
     @(negedge clk);s_valid=1;s_data=16'(i+10);
     #1;assert(s_ready) else $fatal(1,"premature full");
   end
   @(negedge clk);s_valid=0;
   #1;assert(!s_ready && m_valid && occupancy==4 && m_data==10)
     else $fatal(1,"full/first element");
   // Drain and check FIFO order.
   for (int i=0;i<4;i++) begin
     m_ready=1;
     #1;assert(m_valid && m_data==16'(i+10)) else $fatal(1,"order %0d",i);
     @(negedge clk);
   end
   m_ready=0;
   #1;assert(!m_valid && occupancy==0) else $fatal(1,"empty");
   // Queue one flit, then reset while both peers request a transfer.
   @(negedge clk);s_valid=1;s_data=16'hCAFE;
   @(negedge clk);
   #1;assert(m_valid && m_data==16'hCAFE) else $fatal(1,"setup");
   rst_n=0;s_data=16'hBEEF;m_ready=1;
   #1;assert(!s_ready && !m_valid && occupancy==0)
     else $fatal(1,"FIFO advertised a transfer while in reset");
   repeat(2) begin
     @(negedge clk);
     #1;assert(!s_ready && !m_valid && occupancy==0)
       else $fatal(1,"active peer caused a phantom reset transfer");
   end
   rst_n=1;
   #1;assert(s_ready && !m_valid) else $fatal(1,"incorrect reset release");
   @(negedge clk);s_valid=0;
   #1;assert(m_valid && m_data==16'hBEEF && occupancy==1)
     else $fatal(1,"lost first post-reset flit or retained stale payload");
   @(negedge clk);
   #1;assert(!m_valid && occupancy==0) else $fatal(1,"did not drain after reset");
   $display("PASS: FIFO fill, stall, drain, ordering, reset handshake");$finish;
 end
endmodule
