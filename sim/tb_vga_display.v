`timescale 1ns / 1ps

module tb_vga_display;

    // Testbench signals
    reg clk;
    reg rst;
    reg [9:0] hcount;
    reg [9:0] vcount;
    reg hactive;
    reg vactive;
    reg [2:0] sw;
    wire [16:0] rd_addr;
    reg [11:0] rd_data;
    wire [3:0] vga_r;
    wire [3:0] vga_g;
    wire [3:0] vga_b;

    // DUT instantiation
    vga_display uut (
        .clk     (clk),
        .rst     (rst),
        .hcount  (hcount),
        .vcount  (vcount),
        .hactive (hactive),
        .vactive (vactive),
        .sw      (sw),
        .rd_addr (rd_addr),
        .rd_data (rd_data),
        .vga_r   (vga_r),
        .vga_g   (vga_g),
        .vga_b   (vga_b)
    );

    // Clock generation: 25MHz (40ns period)
    initial clk = 0;
    always #20 clk = ~clk;

    // Stimulus and checking
    initial begin
        $display("=== VGA Display & Memory Addressing Testbench ===");
        
        // Initialize
        rst = 1;
        hcount = 0;
        vcount = 0;
        hactive = 0;
        vactive = 0;
        sw = 3'b000;
        rd_data = 12'h000;

        #100;
        rst = 0;
        #40;

        // Test memory addressing mapping
        // Top-left pixel (hcount=0, vcount=0) -> cam_x=0, cam_y=0 -> addr=0
        hcount = 10'd0; vcount = 10'd0;
        #1; 
        if (rd_addr !== 17'd0) $display("FAIL: hcount=0, vcount=0 -> addr=%d (expected 0)", rd_addr);
        else $display("PASS: hcount=0, vcount=0 -> addr=%d", rd_addr);

        // Next pixel (hcount=1, vcount=0) -> cam_x=0 (due to /2 scaling), cam_y=0 -> addr=0
        hcount = 10'd1; vcount = 10'd0;
        #1;
        if (rd_addr !== 17'd0) $display("FAIL: hcount=1, vcount=0 -> addr=%d (expected 0)", rd_addr);
        else $display("PASS: hcount=1, vcount=0 -> addr=%d", rd_addr);

        // hcount=2, vcount=0 -> cam_x=1, cam_y=0 -> addr=1
        hcount = 10'd2; vcount = 10'd0;
        #1;
        if (rd_addr !== 17'd1) $display("FAIL: hcount=2, vcount=0 -> addr=%d (expected 1)", rd_addr);
        else $display("PASS: hcount=2, vcount=0 -> addr=%d", rd_addr);

        // hcount=0, vcount=2 -> cam_x=0, cam_y=1 -> addr=320
        hcount = 10'd0; vcount = 10'd2;
        #1;
        if (rd_addr !== 17'd320) $display("FAIL: hcount=0, vcount=2 -> addr=%d (expected 320)", rd_addr);
        else $display("PASS: hcount=0, vcount=2 -> addr=%d", rd_addr);

        // Bottom-right pixel (hcount=638, vcount=478) -> cam_x=319, cam_y=239
        // addr = 239*320 + 319 = 76480 + 319 = 76799
        hcount = 10'd638; vcount = 10'd478;
        #1;
        if (rd_addr !== 17'd76799) $display("FAIL: hcount=638, vcount=478 -> addr=%d (expected 76799)", rd_addr);
        else $display("PASS: hcount=638, vcount=478 -> addr=%d", rd_addr);

        // Test pipeline and VGA output (pass-through filter sw=0)
        $display("\nTesting VGA output pipeline (1 cycle latency due to active delay)");
        @(posedge clk);
        hactive = 1; vactive = 1;
        rd_data = 12'hA5C; // Arbitrary color
        
        @(posedge clk);
        // On this clock edge, hactive_d and vactive_d become 1
        // vga_r/g/b are registered based on hactive_d and vactive_d, so they will update on the NEXT edge
        
        @(posedge clk);
        // Now vga_r/g/b should have updated
        #1;
        if ({vga_r, vga_g, vga_b} !== 12'hA5C) 
            $display("FAIL: VGA output pipeline, expected A5C, got %h%h%h", vga_r, vga_g, vga_b);
        else 
            $display("PASS: VGA output pipeline correctly outputs %h%h%h", vga_r, vga_g, vga_b);

        // Test blanking period
        @(posedge clk);
        hactive = 0; // enter blanking
        
        @(posedge clk); // hactive_d becomes 0
        @(posedge clk); // vga outputs become 0
        #1;
        if ({vga_r, vga_g, vga_b} !== 12'h000) 
            $display("FAIL: VGA blanking output, expected 000, got %h%h%h", vga_r, vga_g, vga_b);
        else 
            $display("PASS: VGA blanking outputs 000 correctly.");

        #100;
        $display("=== VGA Display Testbench Complete ===");
        $finish;
    end

    // Dump waveforms
    initial begin
        $dumpfile("tb_vga_display.vcd");
        $dumpvars(0, tb_vga_display);
    end

endmodule
