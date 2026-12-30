`timescale 1ns / 1ps
import axi_vip_pkg::*;
import design_1_axi_vip_0_0_pkg::*;

module tb_xorshift_vip;
    localparam xil_axi_ulong BASE = 32'h44A00000;
    localparam bit [31:0] CTRL = 32'h0;
    localparam bit [31:0] STATUS = 32'h4;
    localparam bit [31:0] DATA = 32'h8;
    bit aclk = 1'b0;
    bit aresetn = 1'b0;
    bit passed = 1'b0;
    bit [3:0] phase = 0;
    bit [4:0] sample_count = 0;
    bit [31:0] actual_word = 0;
    bit [31:0] expected_word = 0;
    bit [31:0] before_stop;
    bit [31:0] next_read;
    bit [31:0] reference_words [0:7] = '{
        32'hDCA345EA, 32'h1B5116E6, 32'h951049AA, 32'hD88D00B0,
        32'h1EC7825E, 32'h8DB24146, 32'h9AF81443, 32'h2AC00F2C
    };
    design_1_axi_vip_0_0_mst_t agent;
    design_1_wrapper DUT (.aclk(aclk), .aresetn(aresetn));

    always #5 aclk = ~aclk;

    task automatic write_word(input bit [31:0] offset, input bit [31:0] word,
                              input xil_axi_resp_t expected_resp = XIL_AXI_RESP_OKAY);
        xil_axi_resp_t response;
        agent.AXI4LITE_WRITE_BURST(BASE + offset, 0, word, response);
        if (response !== expected_resp)
            $fatal(1, "Write offset %03h got BRESP=%0d expected %0d",
                   offset, response, expected_resp);
    endtask

    task automatic read_word(input bit [31:0] offset, output bit [31:0] word,
                             input xil_axi_resp_t expected_resp = XIL_AXI_RESP_OKAY);
        xil_axi_resp_t response;
        agent.AXI4LITE_READ_BURST(BASE + offset, 0, word, response);
        if (response !== expected_resp)
            $fatal(1, "Read offset %03h got RRESP=%0d expected %0d",
                   offset, response, expected_resp);
    endtask

    task automatic expect_word(input bit [31:0] offset, input bit [31:0] value);
        bit [31:0] word;
        read_word(offset, word);
        if (word !== value)
            $fatal(1, "Read offset %03h got %08h expected %08h", offset, word, value);
    endtask

    initial begin
        agent = new("xorshift AXI4-Lite master VIP", DUT.design_1_i.axi_vip_0.inst.IF);
        agent.start_master();
        repeat (20) @(negedge aclk);
        aresetn = 1'b1;
        repeat (5) @(posedge aclk);

        phase = 1;
        expect_word(CTRL, 0);
        expect_word(STATUS, 0);
        expect_word(DATA, 32'h05491333);
        $display("PASS reset: RUN=0, VALID=0, DATA=05491333");

        phase = 2;
        for (int trial = 1; trial <= 2; trial++) begin
            write_word(CTRL, 32'h2);
            expect_word(DATA, 32'h05491333);
            for (int i = 0; i < 8; i++) begin
                write_word(CTRL, 32'h4);
                read_word(DATA, actual_word);
                expected_word = reference_words[i];
                if (actual_word !== expected_word)
                    $fatal(1, "Trial %0d sample %0d got %08h expected %08h",
                           trial, i + 1, actual_word, expected_word);
                sample_count = sample_count + 1;
                $display("PASS STEP trial=%0d sample=%0d data=%08h", trial, i + 1, actual_word);
            end
        end

        phase = 3;
        write_word(CTRL, 32'h1);
        expect_word(CTRL, 1);
        expect_word(STATUS, 1);
        read_word(DATA, before_stop);
        repeat (24) @(posedge aclk);
        read_word(DATA, next_read);
        if (before_stop === next_read)
            $fatal(1, "DATA did not change in RUN");
        $display("PASS RUN: VALID=1, DATA=%08h -> %08h", before_stop, next_read);

        phase = 4;
        write_word(CTRL, 32'h0);
        expect_word(CTRL, 0);
        expect_word(STATUS, 0);
        read_word(DATA, before_stop);
        repeat (8) @(posedge aclk);
        expect_word(DATA, before_stop);
        $display("PASS HOLD: VALID=0, DATA=%08h held", before_stop);

        phase = 5;
        read_word(32'hC, next_read, XIL_AXI_RESP_SLVERR);
        write_word(DATA, 32'h1, XIL_AXI_RESP_SLVERR);
        expect_word(DATA, before_stop);
        $display("PASS SLVERR: unmapped read and write to DATA");

        phase = 6;
        passed = 1'b1;
        $display("AXI VIP PASS: reset, RESTART, 16/16 STEP samples, RUN, HOLD and SLVERR");
        repeat (10) @(posedge aclk);
        $finish;
    end

    initial begin
        #50000;
        $fatal(1, "AXI VIP timeout");
    end
endmodule
