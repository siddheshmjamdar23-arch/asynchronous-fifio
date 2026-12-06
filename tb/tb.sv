
`timescale 1ns / 1ps

module Async_fifo_tb;

    parameter WIDTH = 32;
    parameter DEPTH = 16;

    // Write domain signals
    reg we_clk;
    reg we_en;
    reg we_rst;
    reg [WIDTH-1:0] W_data;
    wire full;

    // Read domain signals
    reg re_clk;
    reg re_en;
    reg re_rst;
    wire [WIDTH-1:0] r_data;
    wire empty;

    integer i;
    integer errors = 0;

    // DUT Instantiation
    Async_fifo #(
        .WIDTH(WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .we_clk(we_clk),
        .we_en(we_en),
        .we_rst(we_rst),
        .W_data(W_data),
        .full(full),

        .re_clk(re_clk),
        .re_en(re_en),
        .re_rst(re_rst),
        .r_data(r_data),
        .empty(empty)
    );

    // Write clock generation
    // Time period = 10 ns
    initial we_clk = 0;
    always #5 we_clk = ~we_clk;

    // Read clock generation
    // Time period = 14 ns
    initial re_clk = 0;
    always #7 re_clk = ~re_clk;


    // Task for writing data into FIFO
    task write_fifo;
        input [WIDTH-1:0] data;
        begin
            @(negedge we_clk);

            we_en = 1'b1;
            W_data = data;

            @(posedge we_clk);

            if (!full)
                $display("[%0t] WRITE DATA = %h",
                         $time, W_data);
            else
                $display("[%0t] WRITE BLOCKED: FIFO FULL",
                         $time);

            @(negedge we_clk);
            we_en = 1'b0;
        end
    endtask


    // Task for reading and verifying data
    task read_fifo;
        input [WIDTH-1:0] expected_data;
        begin
            @(negedge re_clk);

            re_en = 1'b1;

            @(posedge re_clk);

            if (!empty) begin
                if (r_data === expected_data)
                    $display("[%0t] READ PASS: DATA = %h",
                             $time, r_data);
                else begin
                    $display("[%0t] READ FAIL: Expected = %h, Got = %h",
                             $time, expected_data, r_data);
                    errors = errors + 1;
                end
            end
            else begin
                $display("[%0t] ERROR: FIFO EMPTY",
                         $time);
                errors = errors + 1;
            end

            @(negedge re_clk);
            re_en = 1'b0;
        end
    endtask


    // Main stimulus block
    initial begin

        $dumpfile("Async_fifo.vcd");
        $dumpvars(0, Async_fifo_tb);

        // Initialize signals
        we_en = 0;
        re_en = 0;
        W_data = 0;

        we_rst = 0;
        re_rst = 0;

        // Apply active-low reset
        #30;
        we_rst = 1;
        re_rst = 1;

        #30;

        // TEST 1: Reset condition
        $display("\n===== TEST 1: RESET CONDITION =====");

        if (empty === 1'b1 && full === 1'b0)
            $display("RESET TEST PASSED");
        else begin
            $display("RESET TEST FAILED");
            errors = errors + 1;
        end


        // TEST 2: Normal write operation
        $display("\n===== TEST 2: WRITE OPERATION =====");

        for (i = 0; i < 8; i = i + 1)
            write_fifo(32'h000000A0 + i);

        // Allow pointer synchronization
        repeat (4) @(negedge re_clk);


        // TEST 3: Normal read operation
        $display("\n===== TEST 3: READ OPERATION =====");

        for (i = 0; i < 8; i = i + 1)
            read_fifo(32'h000000A0 + i);

        repeat (4) @(negedge re_clk);

        if (empty === 1'b1)
            $display("EMPTY FLAG TEST PASSED");
        else begin
            $display("EMPTY FLAG TEST FAILED");
            errors = errors + 1;
        end


        // TEST 4: Fill complete FIFO
        $display("\n===== TEST 4: FIFO FULL CONDITION =====");

        repeat (4) @(negedge we_clk);

        for (i = 0; i < DEPTH; i = i + 1)
            write_fifo(32'h00000100 + i);

        if (full === 1'b1)
            $display("FULL FLAG TEST PASSED");
        else begin
            $display("FULL FLAG TEST FAILED");
            errors = errors + 1;
        end


        // TEST 5: Overflow condition
        $display("\n===== TEST 5: OVERFLOW TEST =====");

        write_fifo(32'hDEADBEEF);

        if (full === 1'b1)
            $display("FIFO REMAINS FULL");
        else begin
            $display("OVERFLOW TEST FAILED");
            errors = errors + 1;
        end


        // TEST 6: Read complete FIFO
        $display("\n===== TEST 6: FIFO EMPTY CONDITION =====");

        repeat (4) @(negedge re_clk);

        for (i = 0; i < DEPTH; i = i + 1)
            read_fifo(32'h00000100 + i);

        if (empty === 1'b1)
            $display("EMPTY FLAG TEST PASSED");
        else begin
            $display("EMPTY FLAG TEST FAILED");
            errors = errors + 1;
        end


        // TEST 7: Underflow condition
        $display("\n===== TEST 7: UNDERFLOW TEST =====");

        @(negedge re_clk);
        re_en = 1'b1;

        repeat (3) @(negedge re_clk);

        re_en = 1'b0;

        if (empty === 1'b1)
            $display("FIFO REMAINS EMPTY");
        else begin
            $display("UNDERFLOW TEST FAILED");
            errors = errors + 1;
        end


        // TEST 8: Pointer wrap-around
        $display("\n===== TEST 8: POINTER WRAP-AROUND =====");

        repeat (4) @(negedge we_clk);

        for (i = 0; i < DEPTH; i = i + 1)
            write_fifo(32'h00000200 + i);

        repeat (4) @(negedge re_clk);

        for (i = 0; i < DEPTH; i = i + 1)
            read_fifo(32'h00000200 + i);


        // TEST 9: Simultaneous read and write
        $display("\n===== TEST 9: SIMULTANEOUS READ/WRITE =====");

        repeat (4) @(negedge we_clk);

        write_fifo(32'h00000301);
        write_fifo(32'h00000302);
        write_fifo(32'h00000303);
        write_fifo(32'h00000304);

        repeat (4) @(negedge re_clk);

        fork
            begin
                write_fifo(32'h00000305);
                write_fifo(32'h00000306);
                write_fifo(32'h00000307);
                write_fifo(32'h00000308);
            end

            begin
                read_fifo(32'h00000301);
                read_fifo(32'h00000302);
                read_fifo(32'h00000303);
                read_fifo(32'h00000304);
            end
        join

        repeat (4) @(negedge re_clk);

        read_fifo(32'h00000305);
        read_fifo(32'h00000306);
        read_fifo(32'h00000307);
        read_fifo(32'h00000308);

        #50;

        if (empty !== 1'b1)
            errors = errors + 1;


        // Final simulation result
        $display("\n====================================");

        if (errors == 0)
            $display("ALL FIFO TESTS PASSED");
        else
            $display("TEST FAILED: TOTAL ERRORS = %0d", errors);

        $display("====================================");

        $finish;
    end

    // Simulation timeout
    initial begin
        #20000;
        $display("SIMULATION TIMEOUT");
        $finish;
    end

endmodule
