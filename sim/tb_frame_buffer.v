`timescale 1ns / 1ps

module tb_frame_buffer;

    // Testbench signals
    reg clk_a;
    reg we_a;
    reg [16:0] addr_a;
    reg [11:0] din_a;

    reg clk_b;
    reg [16:0] addr_b;
    wire [11:0] dout_b;

    // DUT instantiation
    frame_buffer uut (
        .clk_a  (clk_a),
        .we_a   (we_a),
        .addr_a (addr_a),
        .din_a  (din_a),
        .clk_b  (clk_b),
        .addr_b (addr_b),
        .dout_b (dout_b)
    );

    // Clock generation
    // Port A (Camera PCLK, approx 24MHz)
    initial clk_a = 0;
    always #21 clk_a = ~clk_a; 

    // Port B (VGA clock, 25MHz)
    initial clk_b = 0;
    always #20 clk_b = ~clk_b;

    initial begin
        $display("=== Frame Buffer Testbench ===");
        
        // Initialize inputs
        we_a = 0;
        addr_a = 0;
        din_a = 0;
        addr_b = 0;

        #100;
        
        // Write pattern to memory
        $display("Writing test pattern to memory...");
        @(posedge clk_a); #1;
        we_a = 1;
        addr_a = 17'd0; din_a = 12'h123;
        @(posedge clk_a); #1;
        addr_a = 17'd1; din_a = 12'h456;
        @(posedge clk_a); #1;
        addr_a = 17'd76799; din_a = 12'hABC;
        @(posedge clk_a); #1;
        we_a = 0;

        #100;

        // Read pattern from memory
        $display("Reading test pattern from memory...");
        
        // Read addr 0
        @(posedge clk_b); #1;
        addr_b = 17'd0;
        @(posedge clk_b); #1; // Wait for output
        if (dout_b !== 12'h123) $display("FAIL: Read addr 0, expected 123, got %h", dout_b);
        else $display("PASS: Read addr 0, got %h", dout_b);
        
        // Read addr 1
        @(posedge clk_b); #1;
        addr_b = 17'd1;
        @(posedge clk_b); #1;
        if (dout_b !== 12'h456) $display("FAIL: Read addr 1, expected 456, got %h", dout_b);
        else $display("PASS: Read addr 1, got %h", dout_b);

        // Read addr 76799
        @(posedge clk_b); #1;
        addr_b = 17'd76799;
        @(posedge clk_b); #1;
        if (dout_b !== 12'hABC) $display("FAIL: Read addr 76799, expected ABC, got %h", dout_b);
        else $display("PASS: Read addr 76799, got %h", dout_b);

        // Concurrent Write and Read to different addresses
        $display("Testing concurrent write and read...");
        @(posedge clk_a); #1;
        we_a = 1; addr_a = 17'd100; din_a = 12'hFFF;
        @(posedge clk_b); #1;
        addr_b = 17'd0;
        @(posedge clk_a); #1;
        we_a = 0;
        
        @(posedge clk_b); #1;
        addr_b = 17'd100;
        @(posedge clk_b); #1;
        if (dout_b !== 12'hFFF) $display("FAIL: Concurrent read addr 100, expected FFF, got %h", dout_b);
        else $display("PASS: Concurrent read addr 100, got %h", dout_b);

        #100;
        $display("=== Frame Buffer Testbench Complete ===");
        $finish;
    end

    // Dump waveforms
    initial begin
        $dumpfile("tb_frame_buffer.vcd");
        $dumpvars(0, tb_frame_buffer);
    end

endmodule
