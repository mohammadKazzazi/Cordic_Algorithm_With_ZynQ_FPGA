// cordic_core_modular.v
module cordic_atan #(parameter WORD_LEN = 18, NUM_STEPS = 12)(
    input wire clk_i,
    input wire reset_i,
    input wire signed [11:0] x_in,   // 12-bit signed X input
    input wire signed [11:0] y_in,   // 12-bit signed Y input
    output reg signed [15:0] phase_out // 16-bit signed output for angle
);

    // Angle Lookup Table module
    reg signed [15:0] angle_table [0:NUM_STEPS-1];
    initial begin
        angle_table[0]  = 16'd12868; // 0.78515625
        angle_table[1]  = 16'd7596;  // 0.4638671875
        angle_table[2]  = 16'd4016;  // 0.2451171875
        angle_table[3]  = 16'd2040;  // 0.12451171875
        angle_table[4]  = 16'd1024;  // 0.0625
        angle_table[5]  = 16'd512;   // 0.03125
        angle_table[6]  = 16'd256;   // 0.015625
        angle_table[7]  = 16'd128;   // 0.0078125
        angle_table[8]  = 16'd64;    // 0.00390625
        angle_table[9]  = 16'd32;    // 0.001953125
        angle_table[10] = 16'd16;    // 0.0009765625
        angle_table[11] = 16'd8;     // 0.00048828125
    end

    // Pipeline Stage Register Module
    reg signed [WORD_LEN-1:0] x_reg [0:NUM_STEPS];
    reg signed [WORD_LEN-1:0] y_reg [0:NUM_STEPS];
    reg signed [15:0] z_reg [0:NUM_STEPS];
    integer step;

    // Initial setup of input values and reset behavior
    always @(posedge clk_i or posedge reset_i) begin
        if (reset_i) begin
            reset_pipeline();
        end else begin
            initialize_input(x_in, y_in);
            perform_cordic_steps();
            assign_phase_output();
        end
    end

    // Reset Pipeline Values
    task reset_pipeline;
        begin
            for (step = 0; step <= NUM_STEPS; step = step + 1) begin
                x_reg[step] <= 0;
                y_reg[step] <= 0;
                z_reg[step] <= 0;
            end
            phase_out <= 0;
        end
    endtask

    // Initialize Input Values
    task initialize_input(input signed [11:0] x, input signed [11:0] y);
        begin
            x_reg[0] <= {x, 6'b0}; // Left shift for scaling
            y_reg[0] <= {y, 6'b0}; // Left shift for scaling
            z_reg[0] <= 0;         // Initial phase set to zero
        end
    endtask

    // Perform CORDIC Steps
    task perform_cordic_steps;
        begin
            for (step = 0; step < NUM_STEPS; step = step + 1) begin
                if (y_reg[step][WORD_LEN-1] == 1'b0) begin
                    positive_rotation(step);
                end else begin
                    negative_rotation(step);
                end
            end
        end
    endtask

    // Positive Rotation Step
    task positive_rotation(input integer step);
        begin
            x_reg[step+1] <= x_reg[step] + (y_reg[step] >>> step);
            y_reg[step+1] <= y_reg[step] - (x_reg[step] >>> step);
            z_reg[step+1] <= z_reg[step] + angle_table[step];
        end
    endtask

    // Negative Rotation Step
    task negative_rotation(input integer step);
        begin
            x_reg[step+1] <= x_reg[step] - (y_reg[step] >>> step);
            y_reg[step+1] <= y_reg[step] + (x_reg[step] >>> step);
            z_reg[step+1] <= z_reg[step] - angle_table[step];
        end
    endtask

    // Assign Phase Output after CORDIC steps
    task assign_phase_output;
        begin
            phase_out <= z_reg[NUM_STEPS];
        end
    endtask

endmodule
