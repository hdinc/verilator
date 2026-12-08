// DESCRIPTION: Verilator: Verilog Test module
//
// This file ONLY is placed under the Creative Commons Public Domain.
// SPDX-FileCopyrightText: 2026 Wilson Snyder
// SPDX-License-Identifier: CC0-1.0

module t(input clk, a);
  assert property (@(posedge clk) a |-> strong (##[0:$] a));
  assert property (@(posedge clk) a |=> strong (a ##1 a));
  assert property (@(posedge clk) a |-> weak (a ##1 a));
  assert property (@(posedge clk) not strong (a));
  assert property (@(posedge clk) strong (a) and weak (a));
  assert property (@(posedge clk) a or strong (a));
  assert property (@(posedge clk) if (a) strong (a));
  assert property (@(posedge clk) accept_on (a) strong (a));
  cover property (@(posedge clk) a |-> strong (a));

  property nested_strength;
    @(posedge clk) a |-> strong (##[0:$] a);
  endproperty
  assert property (nested_strength);
endmodule
