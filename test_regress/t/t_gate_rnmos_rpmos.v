// DESCRIPTION: Verilator: Verilog Test module
//
// This file ONLY is placed under the Creative Commons Public Domain.
// SPDX-FileCopyrightText: 2026 Wilson Snyder
// SPDX-License-Identifier: CC0-1.0

// verilog_format: off
`define stop $stop
`define checkb(gotv,expv) do if ((gotv) !== (expv)) begin $write("%%Error: %s:%0d:  got='b%x exp='b%x\n", `__FILE__,`__LINE__, (gotv), (expv)); `stop; end while(0);
// verilog_format: on

module t;
  reg d, en;

  // Resistive switches drive pull strength: stronger than weak, weaker than strong
  wire n_weak, p_weak, n_strong, p_strong, n_plain;
  rnmos (n_weak, d, en);
  rpmos (p_weak, d, en);
  rnmos (n_strong, d, en);
  rpmos (p_strong, d, en);
  nmos (n_plain, d, en);
  assign (weak0, weak1) n_weak = ~d;
  assign (weak0, weak1) p_weak = ~d;
  bufif1 (n_strong, ~d, 1'b1);  // Tristate driver, as a tie would not resolve by strength
  bufif1 (p_strong, ~d, 1'b1);
  assign (weak0, weak1) n_plain = ~d;

  initial begin
    d = 1'b1;
    en = 1'b1;
    #1;
    `checkb(n_weak, 1'b1);  // rnmos on: pull beats weak
    `checkb(p_weak, 1'b0);  // rpmos off: only weak driver
    `checkb(n_strong, 1'b0);  // strong beats pull
    `checkb(p_strong, 1'b0);
    `checkb(n_plain, 1'b1);
    d = 1'b0;
    en = 1'b0;
    #1;
    `checkb(n_weak, 1'b1);  // rnmos off: only weak driver
    `checkb(p_weak, 1'b0);  // rpmos on: pull beats weak
    `checkb(n_strong, 1'b1);
    `checkb(p_strong, 1'b1);
    `checkb(n_plain, 1'b1);
    $write("*-* All Finished *-*\n");
    $finish;
  end
endmodule
