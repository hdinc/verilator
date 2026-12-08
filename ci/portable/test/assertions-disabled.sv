module assertions_disabled(input logic clk, req, ack);
  property pending;
    @(posedge clk) req |-> strong(##[0:$] ack);
  endproperty
  assert property (pending);
  assume property (@(posedge clk) req |=> weak(ack ##1 ack));
  cover property (@(posedge clk) req |-> strong(ack));
endmodule
