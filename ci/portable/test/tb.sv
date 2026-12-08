module counter(input logic clk, rst, output logic [7:0] q);
  always_ff @(posedge clk) q <= rst ? 8'd0 : q + 8'd1;
endmodule

module tb;
  logic clk = 0, rst = 1;
  logic [7:0] q;
  counter dut(.*);
  always #5 clk = ~clk;
  initial begin
    $dumpfile("dump.fst"); $dumpvars;
    #12 rst = 0;
    #100;
    if (q != 8'd10) $fatal(1, "bad count %0d", q);
    $display("PASS: q=%0d", q);
    $finish;
  end
endmodule
