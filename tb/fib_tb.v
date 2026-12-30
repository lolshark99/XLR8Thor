`timescale 1ps/1ps
module fib_tb;

    reg clk= 0;
    reg rst = 1;
    wire [31:0] reg_out;
    cpu_top dut(
        .sys_clk(clk),
        .sys_rst(rst),
        .reg_out(reg_out)
    );
    defparam dut.u_imem.MEM_FILE = "testing/c/test.hex";

    always #5 clk = ~clk;
    always @(posedge clk)begin
        if(!rst && dut.ctrl_mem_write && dut.alu_out == 32'h100)begin
            $display("PRINT : %d " , $signed(dut.reg_read2));
        end
    end
    integer i;
    initial begin
        @(posedge clk); #1;
        rst = 0;

        for(i = 0 ; i < 10000; i = i + 1)begin
            if(dut.current_pc == 32'h8 && dut.fetched_instr == 32'h0000006f)begin
               $display("Done after %0d cycles, x10 = %0d , reg_out = %0d", i, dut.u_rf.regis[10] , reg_out);
               $finish; 
            end
            @(posedge clk) ; #1;
        end
        $display("TIMEOUT at PC = %h", dut.current_pc);
        $finish;
    end

endmodule
