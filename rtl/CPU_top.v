`default_nettype none

module cpu_top (
    input wire sys_clk,
    input wire sys_rst,
    output reg [31:0] reg_out
);

    // =====================================================
    //  ALL WIRES (declared first, so any block can use them)
    // =====================================================
    // --- fetch ---
    wire [31:0] current_pc;      // address of the instruction being run
    wire [31:0] next_seq_pc;     // current_pc + 4
    wire [31:0] fetched_instr;   // instruction read from ROM

    // --- instruction fields ---
    wire [6:0] instr_opcode = fetched_instr[6:0];
    wire [4:0] instr_rd     = fetched_instr[11:7];
    wire [2:0] instr_funct3 = fetched_instr[14:12];
    wire [4:0] instr_rs1    = fetched_instr[19:15];
    wire [4:0] instr_rs2    = fetched_instr[24:20];
    wire       instr_bit30  = fetched_instr[30];

    // --- control unit outputs ---
    wire       ctrl_reg_write;
    wire       ctrl_alu_src;
    wire [1:0] ctrl_alu_a_sel;
    wire [3:0] ctrl_alu_ctrl;
    wire       ctrl_mem_read;
    wire       ctrl_mem_write;
    wire [1:0] ctrl_wb_sel;
    wire       ctrl_branch;
    wire       ctrl_jal;
    wire       ctrl_jalr;
    wire       ctrl_illegal;

    // --- data values ---
    wire [31:0] imm_value;       // constant from imm gen
    wire [31:0] reg_read1;       // value of register rs1
    wire [31:0] reg_read2;       // value of register rs2
    reg  [31:0] alu_in_a;        // ALU first input  (MUX A)
    wire [31:0] alu_in_b;        // ALU second input (MUX B)
    wire [31:0] alu_out;         // ALU result
    wire        alu_is_zero;     // unused
    wire [31:0] mem_rdata;       // value loaded from RAM
    reg  [31:0] wb_data;         // value saved into rd (WB MUX)

    // --- branch decision ---
    wire        branch_cond_met; // comparator: is the condition true?
    wire        branch_taken;    // branch instruction AND condition true

    // =====================================================
    //  FETCH
    // =====================================================
    pc u_pc (
        .clk       (sys_clk),
        .rst       (sys_rst),
        .branch    (branch_taken),   // jump if this is a branch AND the condition is true
        .jal       (ctrl_jal),
        .jalr      (ctrl_jalr),
        .immediate (imm_value),      // jump offset
        .rs1_data  (reg_read1),      // base address for JALR
        .pc        (current_pc),
        .pc_plus4  (next_seq_pc)
    );

    imem u_imem (
        .addr  (current_pc),
        .instr (fetched_instr)
    );

    // =====================================================
    //  DECODE
    // =====================================================
    Control_Unit u_cu (
        .opcode    (instr_opcode),
        .funct3    (instr_funct3),
        .funct7    (instr_bit30),
        .reg_write (ctrl_reg_write),
        .alu_src   (ctrl_alu_src),
        .alu_a_sel (ctrl_alu_a_sel),
        .alu_ctrl  (ctrl_alu_ctrl),
        .mem_read  (ctrl_mem_read),
        .mem_write (ctrl_mem_write),
        .wb_sel    (ctrl_wb_sel),
        .branch    (ctrl_branch),
        .jal       (ctrl_jal),
        .jalr      (ctrl_jalr),
        .illegal   (ctrl_illegal)
    );

    imm_gen u_imm (
        .instr (fetched_instr),
        .imm   (imm_value)
    );

    reg_file u_rf (
        .clk    (sys_clk),
        .we     (ctrl_reg_write),
        .rs1    (instr_rs1),
        .rs2    (instr_rs2),
        .rd     (instr_rd),
        .mess   (wb_data),
        .rs1_op (reg_read1),
        .rs2_op (reg_read2)
    );

    // =====================================================
    //  EXECUTE
    // =====================================================
    always @(*) begin
        case (ctrl_alu_a_sel)
            2'b00:   alu_in_a = reg_read1;     // rs1 (normal)
            2'b01:   alu_in_a = current_pc;    // PC  (AUIPC)
            2'b10:   alu_in_a = 32'b0;         // 0   (LUI)
            default: alu_in_a = reg_read1;
        endcase
    end

    assign alu_in_b = ctrl_alu_src ? imm_value : reg_read2;

    ALU u_alu (
        .a       (alu_in_a),
        .b       (alu_in_b),
        .opr_sel (ctrl_alu_ctrl),
        .res     (alu_out),
        .zero    (alu_is_zero)
    );

    // --- branch comparator ---
    Branch_Comparator u_bc (
        .rs1       (reg_read1),
        .rs2       (reg_read2),
        .funct3    (instr_funct3),
        .cond_true (branch_cond_met)
    );

    assign branch_taken = ctrl_branch & branch_cond_met;

    // =====================================================
    //  MEMORY
    // =====================================================
    dmem u_dmem (
        .clk        (sys_clk),
        .write_per  (ctrl_mem_write),  // store?
        .read_per   (ctrl_mem_read),   // load?
        .address    (alu_out),         // address = rs1 + offset
        .write_data (reg_read2),       // value to store comes from rs2
        .read_data  (mem_rdata)
    );

    // =====================================================
    //  WRITE-BACK
    // =====================================================
    always @(*) begin
        case (ctrl_wb_sel)
            2'b00:   wb_data = alu_out;        // ALU result
            2'b01:   wb_data = mem_rdata;      // loaded from RAM
            2'b10:   wb_data = next_seq_pc;    // PC + 4 (JAL / JALR)
            default: wb_data = 32'b0;
        endcase
    end
    always @(posedge sys_clk) begin
        if (sys_rst)
            reg_out <= 32'b0;
        else if (ctrl_mem_write && alu_out == 32'h100)
            reg_out <= reg_read2;
    end
endmodule

`default_nettype wire