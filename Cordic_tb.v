`timescale 1ns / 1ps

module cordic_atan_tb;

    // Inputs
    reg clk_i;
    reg reset_i;
    reg signed [11:0] xin [0:49];
    reg signed [11:0] yin [0:49];
    reg signed [11:0] x;
    reg signed [11:0] y;

    // Load input values from files
    initial $readmemh("xin.txt", xin);
    initial $readmemh("yin.txt", yin);

    // Outputs
    wire signed [15:0] phase_out;

    reg [8:0] index = 0; // index counter

    // Instantiate the CORDIC core module
    cordic_atan uut (
        .clk_i(clk_i), 
        .reset_i(reset_i), 
        .x_in(x), 
        .y_in(y), 
        .phase_out(phase_out)
    );

    integer result_file;
    integer result_file_hex;

    // Initial setup
    initial begin 
        clk_i = 0;
        reset_i = 1;
        x <= xin[0];
        y <= yin[0];
        result_file = $fopen("cordic_output.txt", "w");
        result_file_hex = $fopen("cordic_output_hex.txt", "w");

        #10
        reset_i = 0;

    end


    // Clock generation
    always #5 clk_i = ~clk_i;

    // Main test logic
    always @(posedge clk_i) begin 
        if (index == 60) begin
            $fclose(result_file);
            $finish();
        end else if (index > 9 && index < 50) begin
            $fwrite(result_file, "%d \n", phase_out);
            $fwrite(result_file_hex, "%h \n", phase_out);
            x <= xin[index+1]; 
            y <= yin[index+1];
        end else if (index >= 50) begin
            $fwrite(result_file, "%d \n", phase_out);
            $fwrite(result_file_hex, "%h \n", phase_out);

        end else begin
            x <= xin[index+1]; 
            y <= yin[index+1];
        end

        index <= index + 1;
    end
      
endmodule
