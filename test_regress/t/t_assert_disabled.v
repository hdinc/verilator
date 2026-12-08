// DESCRIPTION: Verilator: Verilog Test module
//
// This file ONLY is placed under the Creative Commons Public Domain.
// SPDX-FileCopyrightText: 2026 Antmicro
// SPDX-License-Identifier: CC0-1.0

// verilog_format: off
`define stop $stop
`define checkd(gotv,expv) do if ((gotv) !== (expv)) begin $write("%%Error: %s:%0d:  got=%0d exp=%0d\n", `__FILE__,`__LINE__, (gotv), (expv)); `stop; end while(0);
// verilog_format: on

interface disabled_checks(input logic clk);
  property pending;
    @(posedge clk) 1'b1 |-> strong (##[0:$] 1'b0);
  endproperty
  assert property (pending);
  assume property (@(posedge clk) strong (1'b1 ##1 1'b0));
  cover property (@(posedge clk) 1'b1 |-> weak (1'b0));
endinterface

module t (
    input clk
);

  integer action_hits = 0;
  integer cyc = 0;
  disabled_checks checks(clk);

  property pending;
    @(posedge clk) s_eventually 1'b0;
  endproperty
  assert property (pending) action_hits++;
  else action_hits--;

  sequence unused_empty;
    1'b1[*0];
  endsequence

  assert property (@(posedge clk) strong (1'b1 ##5 1'b0)) action_hits++;
  else action_hits--;
  assert property (@(posedge clk) 1'b1 |-> strong (##[0:$] 1'b0)) action_hits++;
  else action_hits--;
  assume property (@(posedge clk) 1'b1 |=> weak (1'b0)) action_hits++;
  else action_hits--;
  cover property (@(posedge clk) 1'b1 |-> strong (1'b0)) action_hits++;
  cover sequence (@(posedge clk) 1'b1 ##1 1'b0) action_hits++;
  restrict property (@(posedge clk) 1'b1 |-> strong (1'b0));
  assert property (@(posedge clk) eventually [0:3] 1'b0) action_hits++;
  else action_hits--;

  assert property (@(posedge clk) ##1 1'b1) action_hits++;
  else action_hits--;

  always @(posedge clk) begin
    cyc++;
    assert (0);
    assert property (1'b1 |-> strong (##[0:$] 1'b0)) action_hits++;
    else action_hits--;
    if (cyc == 4) begin
      `checkd(action_hits, 0);
      $write("*-* All Finished *-*\n");
      $finish;
    end
  end

endmodule
