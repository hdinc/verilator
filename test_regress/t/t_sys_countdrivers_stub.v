// DESCRIPTION: Verilator: Verilog Test module
//
// This file ONLY is placed under the Creative Commons Public Domain.
// SPDX-FileCopyrightText: 2026 Wilson Snyder
// SPDX-License-Identifier: CC0-1.0

// verilog_format: off
`define stop $stop
`define checkh(gotv,expv) do if ((gotv) !== (expv)) begin $write("%%Error: %s:%0d:  got='h%x exp='h%x\n", `__FILE__,`__LINE__, (gotv), (expv)); `stop; end while(0);
// verilog_format: on

module t;
  wire w;
  assign w = 1'b1;
  assign w = 1'b0;

  initial begin
    `checkh($countdrivers(w), 1'b0);
    if ($countdrivers(w)) $stop;
    $write("*-* All Finished *-*\n");
    $finish;
  end
endmodule
