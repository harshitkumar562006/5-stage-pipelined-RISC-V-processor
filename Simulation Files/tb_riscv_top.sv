`timescale 1ns / 1ps

module tb_riscv_top;
    logic clk = 0;
    logic rst = 1;
    always #5 clk = ~clk; // 100 MHz

    wire        halted, retire_valid, retire_rd_we;
    wire [3:0]  trap_cause;
    wire [31:0] trap_pc, retire_pc, retire_instr, retire_rd_data;
    wire [4:0]  retire_rd;

    riscv_top #(.IMEM_FILE("instr.mem")) dut (
        .clk(clk), .rst(rst), .halted(halted), .trap_cause(trap_cause), .trap_pc(trap_pc),
        .retire_valid(retire_valid), .retire_pc(retire_pc), .retire_instr(retire_instr),
        .retire_rd_we(retire_rd_we), .retire_rd(retire_rd), .retire_rd_data(retire_rd_data)
    );

    riscv_scoreboard sb (
        .clk(clk), .rst(rst), .halted(halted), .trap_cause(trap_cause), .trap_pc(trap_pc),
        .retire_valid(retire_valid), .retire_pc(retire_pc), .retire_instr(retire_instr),
        .retire_rd_we(retire_rd_we), .retire_rd(retire_rd), .retire_rd_data(retire_rd_data),
        .dmem_addr(dut.dmem_addr), .dmem_wstrb(dut.dmem_wstrb), .dmem_wdata(dut.dmem_wdata)
    );

    pipeline_monitor mon (
        .clk(clk), .rst(rst),
        .stall(dut.u_core.stall), .flush(dut.u_core.flush), .redirect(dut.u_core.ex_redirect),
        .pc(dut.u_core.if_pc), .if_id_valid(dut.u_core.if_id_valid),
        .if_id_instr(dut.u_core.if_id_instr), .id_ex_valid(dut.u_core.id_ex_valid),
        .id_ex_rs1(dut.u_core.id_ex_rs1), .id_ex_rs2(dut.u_core.id_ex_rs2),
        .ex_mem_mem_read(dut.u_core.ex_mem_mem_read), .ex_mem_rd(dut.u_core.ex_mem_rd),
        .forward_a(dut.u_core.forward_a), .forward_b(dut.u_core.forward_b)
    );

    string memdir = "";         
    int tests_run = 0, tests_failed = 0, check_errors = 0, errors_before;
    int cycles;

    task automatic check(input string what, input logic [31:0] got, input logic [31:0] exp);
        if (got !== exp) begin
            check_errors++;
            $display("  FAIL: %s = %08h, expected %08h", what, got, exp);
        end
    endtask
    task automatic check_reg(input int n, input logic [31:0] exp);
        check($sformatf("x%0d", n), (n == 0) ? 32'd0 : dut.u_core.u_regfile.regs[n], exp);
    endtask
    task automatic check_mem(input int byte_addr, input logic [31:0] exp);
        check($sformatf("mem[0x%03h]", byte_addr), dut.u_dmem.mem[byte_addr >> 2], exp);
    endtask

    task automatic clear_memories();
        for (int i = 0; i < 1024; i++) begin
            dut.u_imem.mem[i] = 32'h0000_0013;
            dut.u_dmem.mem[i] = 32'd0;
        end
    endtask

    task automatic load_program(input string file);
        int fd;
        string path = {memdir, file};
        fd = $fopen(path, "r");
        if (fd == 0) begin
            $display("FAIL: cannot open '%s'. Add programs/*.mem to the simulation sources", path);
            $display("      (Vivado) or pass +MEMDIR=<folder>/ on the command line.");
            $finish;
        end
        $fclose(fd);
        $readmemh(path, dut.u_imem.mem);
    endtask

    task automatic run(input int max_cycles);
        errors_before = sb.errors + mon.errors + check_errors;
        @(negedge clk) rst = 1;
        repeat (2) @(negedge clk);             
        sb.init();                  //counters are cleared
        mon.clear();
        for (int i = 0; i < 1024; i++) sb.imem[i] = dut.u_imem.mem[i];
        @(negedge clk);
        rst = 0;
        cycles = 0;
        while (!halted && cycles < max_cycles) begin
            @(negedge clk);
            cycles++;
        end
        if (!halted) begin
            check_errors++;
            $display("  FAIL: timeout after %0d cycles (PC=%08h)", max_cycles, dut.u_core.if_pc);
        end
        repeat (4) @(negedge clk);        
        for (int i = 1; i < 32; i++)
            check($sformatf("final x%0d vs model", i), dut.u_core.u_regfile.regs[i], sb.x[i]);
        for (int i = 0; i < 1024; i++)
            if (dut.u_dmem.mem[i] !== sb.mem[i])
                check($sformatf("final mem word %0d vs model", i), dut.u_dmem.mem[i], sb.mem[i]);
    endtask

    task automatic verdict(input string name);
        tests_run++;
        if (sb.errors + mon.errors + check_errors == errors_before)
            $display("PASS  %-28s cycles=%0d retired=%0d stalls=%0d redirects=%0d",
                     name, cycles, sb.retired, mon.n_stall, mon.n_redirect);
        else begin
            tests_failed++;
            $display("FAIL  %s", name);
        end
    endtask

    task automatic trap_test(input string name, input logic [31:0] bad_instr,
                             input logic [3:0] cause);
        clear_memories();
        dut.u_imem.mem[0] = 32'h0070_0393;
        dut.u_imem.mem[1] = bad_instr;
        dut.u_imem.mem[2] = 32'h0010_0313;
        dut.u_imem.mem[3] = 32'h0470_2023;
        dut.u_imem.mem[4] = 32'h0010_0073;
        run(100);
        check("trap_cause", trap_cause, cause);
        check("trap_pc", trap_pc, 32'd4);
        check_reg(5, 0); check_reg(6, 0); check_reg(7, 7); check_mem(64, 0);
        verdict(name);
    endtask

    initial begin
        bit has_dir;
        has_dir = $value$plusargs("MEMDIR=%s", memdir);
        if ($test$plusargs("DUMP")) begin
            $dumpfile("tb_riscv_top.vcd");
            $dumpvars(0, tb_riscv_top);
        end
        $display("=== RV32I 5-stage pipeline: integrated regression ===");
        #1;

        for (int i = 0; i < 1024; i++) dut.u_dmem.mem[i] = 32'd0;
        load_program("instr.mem");
        run(1000);
        check_reg(3, 13); check_reg(4, 3);  check_reg(5, 2);  check_reg(6, 11);
        check_reg(7, 9);  check_reg(8, 80); check_reg(9, 10); check_reg(11, -4);
        check_reg(12, 1); check_reg(13, 0); check_reg(14, 8); check_reg(16, 14);
        check_reg(17, 13); check_reg(18, 23); check_reg(19, -16); check_reg(21, 240);
        check_reg(22, -4); check_reg(23, 65532); check_reg(24, 0); check_reg(25, 2);
        check_reg(27, 2); check_reg(30, 55); check_reg(31, 32'h600D_C0DE);
        check_mem('h100, 13); check_mem('h104, 32'hFFFC_00F0); check_mem('h200, 55);
        check_mem('h204, 23); check_mem('h208, 13); check_mem('h20C, 32'h600D_C0DE);
        check("trap cause (ebreak)", trap_cause, 3);
        verdict("T7 program.S (instr.mem)");

        clear_memories(); load_program("t1_alu.mem"); run(200);
        check_reg(3, -5); check_reg(4, -11); check_reg(5, 0); check_reg(6, 32'hFFFF_FFFB);
        check_reg(7, 32'hFFFF_FFF8); check_reg(8, 32'hFFFF_FFC0); check_reg(9, 32'h1FFF_FFFF);
        check_reg(10, -1); check_reg(11, 1); check_reg(12, 0); check_reg(13, 1); check_reg(14, 1);
        check_reg(15, 32'hFFFF_FFFC); check_reg(16, 32'h103); check_reg(17, 32'h7F8);
        check_reg(18, 32'h8000_0000); check_reg(19, 1); check_reg(20, -1);
        check_reg(21, 32'hABCD_E000); check_reg(22, 32'h1054); check_reg(23, 0);
        check_reg(24, 2); check_reg(25, 32'h403); check_reg(26, 32'h0300_0000);
        verdict("T1 basic ALU");

        clear_memories(); load_program("t2_forwarding.mem"); run(200);
        check_reg(2, 6); check_reg(4, 200); check_reg(6, 4); check_reg(9, 18);
        check_reg(10, 0); check_reg(12, 77); check_reg(17, 32'h1234_5678);
        check_reg(18, 32'h6C); check_reg(19, 32'h6C);
        check_mem(0, 32'h55); check_mem(4, 32'h66); check_mem(8, 32'h55);
        check("EX/MEM forwarding on rs1 seen", mon.n_fa_exmem > 0, 1);
        check("EX/MEM forwarding on rs2 seen", mon.n_fb_exmem > 0, 1);
        check("MEM/WB forwarding on rs1 seen", mon.n_fa_memwb > 0, 1);
        check("MEM/WB forwarding on rs2 seen", mon.n_fb_memwb > 0, 1);
        check("stall count", mon.n_stall, 0);
        verdict("T2 forwarding");

        clear_memories(); load_program("t3_loaduse.mem"); run(200);
        check_reg(3, 80); check_reg(5, 41); check_reg(9, 40); check_reg(10, 40);
        check_reg(11, 0); check_reg(13, 32'h60000); check_reg(15, 14); check_reg(16, 0);
        check_reg(19, 43); check_mem(8, 40);
        check("stall count", mon.n_stall, 5);
        check("retired (each instruction once)", sb.retired, 24);
        verdict("T3 load-use hazard");

        clear_memories(); load_program("t4_branch.mem"); run(300);
        check_reg(3, 0); check_reg(4, 9); check_reg(10, 0); check_reg(11, 6); check_mem(0, 0);
        check("redirects (6 forward + 2 loop)", mon.n_redirect, 8);
        verdict("T4 branches");

        clear_memories(); load_program("t5_jump.mem"); run(200);
        check_reg(1, 8); check_reg(2, 32'h14); check_reg(3, 32'h20); check_reg(4, 32'h28);
        check_reg(5, 32'h30); check_reg(6, 32'h30); check_reg(10, 100);
        check("trap_pc (final ebreak)", trap_pc, 32'h38);
        verdict("T5 JAL / JALR");

        clear_memories(); load_program("t6_memory.mem"); run(200);
        check_reg(2, 32'hFFFF_FFEF); check_reg(3, 32'hFFFF_FFCD); check_reg(4, 32'hFFFF_FFAB);
        check_reg(5, 32'hFFFF_FF89); check_reg(6, 32'h89); check_reg(7, 32'hFFFF_CDEF);
        check_reg(8, 32'hFFFF_89AB); check_reg(9, 32'h89AB); check_reg(10, 32'h89AB_CDEF);
        check_reg(15, 32'h4433_2211); check_reg(16, 32'h2211_CDEF); check_reg(18, 32'h89AB_CDEF);
        check_reg(19, 32'hEF); check_reg(20, 32'hCDEF); check_mem(12, 32'h89AB_CDEF);
        verdict("T6 loads and stores");

        clear_memories(); load_program("fibonacci.mem"); run(500);
        check_reg(10, 144); check_reg(11, 89);
        check_mem('h100, 0); check_mem('h104, 1); check_mem('h108, 1); check_mem('h10C, 2);
        check_mem('h110, 3); check_mem('h114, 5); check_mem('h118, 8); check_mem('h11C, 13);
        check_mem('h120, 21); check_mem('h124, 34); check_mem('h128, 55); check_mem('h12C, 89);
        verdict("fibonacci");

        clear_memories(); load_program("array_sum.mem"); run(500);
        check_reg(10, 165); check_mem('h200, 165); check_mem('h100, 3); check_mem('h124, 30);
        check("stall count", mon.n_stall, 10);
        verdict("array_sum");

        clear_memories(); load_program("bubble_sort.mem"); run(3000);
        check_mem('h100, -7); check_mem('h104, -3); check_mem('h108, 0);  check_mem('h10C, 2);
        check_mem('h110, 2);  check_mem('h114, 5);  check_mem('h118, 9);  check_mem('h11C, 12);
        check_reg(10, -7); check_reg(11, 12);
        verdict("bubble_sort");

        clear_memories(); load_program("alu_test.mem"); run(2000);
        check_reg(28, 60); check_reg(29, 0); check_mem('h300, 60); check_mem('h304, 0);
        verdict("alu_test (60 cases)");

        trap_test("trap: illegal instruction", 32'hFFFF_FFFF, 4'd2);
        trap_test("trap: illegal funct7",      32'h4020_9233, 4'd2);
        trap_test("trap: ECALL",               32'h0000_0073, 4'd11);
        trap_test("trap: EBREAK",              32'h0010_0073, 4'd3);
        trap_test("trap: misaligned LW",       32'h0020_2283, 4'd4);
        trap_test("trap: misaligned LH",       32'h0010_1283, 4'd4);
        trap_test("trap: misaligned SW",       32'h0070_2123, 4'd6);
        trap_test("trap: misaligned SH",       32'h0070_10A3, 4'd6);
        trap_test("trap: misaligned JALR",     32'h0020_02E7, 4'd0);
        trap_test("trap: misaligned branch",   32'h0000_0363, 4'd0);

        clear_memories(); load_program("fibonacci.mem");
        @(negedge clk) rst = 1;
        sb.init();
        for (int i = 0; i < 1024; i++) sb.imem[i] = dut.u_imem.mem[i];
        repeat (2) @(negedge clk);
        rst = 0;
        repeat (23) @(negedge clk);            
        run(500);                              
        check_reg(10, 144);
        verdict("reset during execution");

        $display("=====================================================");
        if (tests_failed == 0)
            $display("ALL TESTS PASSED (%0d/%0d)", tests_run, tests_run);
        else
            $display("TESTS FAILED: %0d of %0d", tests_failed, tests_run);
        $finish;
    end

    initial begin                               //global display
        #2_000_000;
        $display("FAIL: global simulation timeout");
        $finish;
    end
endmodule
