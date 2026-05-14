//============================================================================
// Testbench: tb_image_filter
// Description: Verifies the image filter module for all 7 switch positions.
//              Tests:
//              000 - Raw pass-through
//              001 - Color Inversion (Negative)
//              010 - Red Channel Isolation
//              011 - Green Channel Isolation
//              100 - Blue Channel Isolation
//              101 - Grayscale conversion
//              110 - Thresholding (Binary Black & White)
//
//              Edge cases tested: all-black, all-white, mid-gray, specific colors
//============================================================================

`timescale 1ns / 1ps

module tb_image_filter;

    //------------------------------------------------------------------------
    // Testbench signals
    //------------------------------------------------------------------------
    reg  [11:0] pixel_in;
    reg  [2:0]  sw;
    wire [11:0] pixel_out;

    //------------------------------------------------------------------------
    // DUT instantiation (threshold = 8, default)
    //------------------------------------------------------------------------
    image_filter #(
        .THRESHOLD(4'h8)
    ) uut (
        .pixel_in  (pixel_in),
        .sw        (sw),
        .pixel_out (pixel_out)
    );

    //------------------------------------------------------------------------
    // Test variables
    //------------------------------------------------------------------------
    integer pass_count = 0;
    integer fail_count = 0;
    integer test_num = 0;

    //------------------------------------------------------------------------
    // Task: Check expected output
    //------------------------------------------------------------------------
    task check;
        input [11:0] expected;
        input [255:0] test_name; // String description (fixed width for Verilog)
        begin
            test_num = test_num + 1;
            #10; // Allow combinational propagation
            if (pixel_out === expected) begin
                $display("PASS [Test %0d] %0s: in=0x%03h, sw=%b -> out=0x%03h",
                         test_num, test_name, pixel_in, sw, pixel_out);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL [Test %0d] %0s: in=0x%03h, sw=%b -> out=0x%03h (expected 0x%03h)",
                         test_num, test_name, pixel_in, sw, pixel_out, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    //------------------------------------------------------------------------
    // Test stimulus
    //------------------------------------------------------------------------
    initial begin
        $display("=== Image Filter Testbench ===\n");

        //====================================================================
        // Test Group 1: Pass-Through (sw = 3'b000)
        //====================================================================
        $display("--- Mode 000: Pass-Through ---");
        sw = 3'b000;

        pixel_in = 12'h000; check(12'h000, "Black pass-through");
        pixel_in = 12'hFFF; check(12'hFFF, "White pass-through");
        pixel_in = 12'h888; check(12'h888, "Mid-gray pass-through");
        pixel_in = 12'hF00; check(12'hF00, "Red pass-through");
        pixel_in = 12'h0F0; check(12'h0F0, "Green pass-through");
        pixel_in = 12'h00F; check(12'h00F, "Blue pass-through");
        pixel_in = 12'hA5C; check(12'hA5C, "Arbitrary pass-through");

        //====================================================================
        // Test Group 2: Color Inversion / Negative (sw = 3'b001)
        //====================================================================
        $display("\n--- Mode 001: Color Inversion ---");
        sw = 3'b001;

        pixel_in = 12'h000; check(12'hFFF, "Black inverted to white");
        pixel_in = 12'hFFF; check(12'h000, "White inverted to black");
        pixel_in = 12'h888; check(12'h777, "Mid-gray inversion");
        pixel_in = 12'hF00; check(12'h0FF, "Red inverted to cyan");
        pixel_in = 12'h0F0; check(12'hF0F, "Green inverted to magenta");
        pixel_in = 12'h00F; check(12'hFF0, "Blue inverted to yellow");
        pixel_in = 12'hA5C; check(12'h5A3, "Arbitrary inversion");

        //====================================================================
        // Test Group 3: Red Channel Isolation (sw = 3'b010)
        //====================================================================
        $display("\n--- Mode 010: Red Channel Isolation ---");
        sw = 3'b010;

        pixel_in = 12'h000; check(12'h000, "Black red isolation");
        pixel_in = 12'hFFF; check(12'hF00, "White red isolation");
        pixel_in = 12'hF00; check(12'hF00, "Pure red isolation");
        pixel_in = 12'h0F0; check(12'h000, "Pure green -> black");
        pixel_in = 12'h00F; check(12'h000, "Pure blue -> black");
        pixel_in = 12'hA5C; check(12'hA00, "Arbitrary red isolation");

        //====================================================================
        // Test Group 4: Green Channel Isolation (sw = 3'b011)
        //====================================================================
        $display("\n--- Mode 011: Green Channel Isolation ---");
        sw = 3'b011;
        pixel_in = 12'hA5C; check(12'h050, "Arbitrary green isolation");

        //====================================================================
        // Test Group 5: Blue Channel Isolation (sw = 3'b100)
        //====================================================================
        $display("\n--- Mode 100: Blue Channel Isolation ---");
        sw = 3'b100;
        pixel_in = 12'hA5C; check(12'h00C, "Arbitrary blue isolation");

        //====================================================================
        // Test Group 6: Grayscale Conversion (sw = 3'b101)
        //====================================================================
        $display("\n--- Mode 101: Grayscale Conversion ---");
        sw = 3'b101;
        // luma = (10*5 + 5*9 + 12*2) / 16 = (50 + 45 + 24) / 16 = 119 / 16 = 7
        pixel_in = 12'hA5C; check(12'h777, "Arbitrary grayscale");

        //====================================================================
        // Test Group 7: Thresholding / B&W (sw = 3'b110)
        //====================================================================
        $display("\n--- Mode 110: Thresholding (threshold=8) ---");
        sw = 3'b110;

        // Black: luma = 0 < 8 -> black
        pixel_in = 12'h000; check(12'h000, "Black threshold");

        // White: luma = 15 >= 8 -> white
        pixel_in = 12'hFFF; check(12'hFFF, "White threshold");

        // Mid-gray (0x888): luma = 8 >= 8 -> white
        pixel_in = 12'h888; check(12'hFFF, "Mid-gray threshold (borderline)");

        // Dark gray (0x777): luma = 7 < 8 -> black
        pixel_in = 12'h777; check(12'h000, "Dark gray threshold (below)");

        // Pure red (0xF00): luma = 4 < 8 -> black
        pixel_in = 12'hF00; check(12'h000, "Pure red threshold");

        // Pure green (0x0F0): luma = 8 >= 8 -> white
        pixel_in = 12'h0F0; check(12'hFFF, "Pure green threshold");

        // Pure blue (0x00F): luma = 1 < 8 -> black
        pixel_in = 12'h00F; check(12'h000, "Pure blue threshold");

        //====================================================================
        // Results Summary
        //====================================================================
        $display("\n=== Results Summary ===");
        $display("Passed: %0d / %0d", pass_count, test_num);
        $display("Failed: %0d / %0d", fail_count, test_num);
        if (fail_count == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("SOME TESTS FAILED!");

        $display("\n=== Image Filter Testbench Complete ===");
        $finish;
    end

    //------------------------------------------------------------------------
    // Dump waveforms
    //------------------------------------------------------------------------
    initial begin
        $dumpfile("tb_image_filter.vcd");
        $dumpvars(0, tb_image_filter);
    end

endmodule
