`timescale 1ns/1ps

module csr_irq_unit(
    input         clk,
    input         reset,

    input [11:0] irq_pending,       //中断向量
    input         irq_enable,
    input  [31:0] trap_pc,

    input         csr_valid,
    input  [1:0] csr_cmd,
    input  [11:0] csr_addr,
    input  [31:0] csr_wdata,
    output reg [31:0] csr_rdata,

    input         mret,

    output        irq_taken,
    output [31:0] irq_pc,
    output        mret_taken,
    output [31:0] mret_pc
);

    localparam CSR_MSTATUS = 12'h300;
    localparam CSR_MIE     = 12'h304;
    localparam CSR_MTVEC   = 12'h305;
    localparam CSR_MEPC    = 12'h341;
    localparam CSR_MCAUSE  = 12'h342;
    localparam CSR_MIP     = 12'h344;

    localparam CSR_CMD_WRITE = 2'b01;
    localparam CSR_CMD_SET   = 2'b10;
    localparam CSR_CMD_CLEAR = 2'b11;
    localparam IRQ_MSOFT  = 3;
    localparam MSTATUS_MIE  = 3;
    localparam MSTATUS_MPIE = 7;
    localparam IRQ_MTIMER   = 7;
    localparam IRQ_MEXT     = 11;

    
    reg [31:0] mstatus;
    reg [31:0] mie;
    reg [31:0] mtvec;
    reg [31:0] mepc;
    reg [31:0] mcause;
    reg [31:0] mip;

    function [31:0] apply_csr_cmd;
        input [31:0] old_value;
        input [31:0] write_value;
        input [1:0]  cmd;
        begin
            case (cmd)
                CSR_CMD_WRITE: apply_csr_cmd = write_value;
                CSR_CMD_SET:   apply_csr_cmd = old_value | write_value;
                CSR_CMD_CLEAR: apply_csr_cmd = old_value & ~write_value;
                default:       apply_csr_cmd = old_value;
            endcase
        end
    endfunction

  wire soft_ready;
  wire timer_ready;
  wire ext_ready;
  wire any_irq_ready;
  wire [31:0] irq_cause;
  
  assign soft_ready  = mie[IRQ_MSOFT]  && mip[IRQ_MSOFT];
  assign timer_ready = mie[IRQ_MTIMER] && mip[IRQ_MTIMER];
  assign ext_ready   = mie[IRQ_MEXT]   && mip[IRQ_MEXT];
  
  assign any_irq_ready = ext_ready || timer_ready || soft_ready;
  
  assign irq_cause =
      ext_ready   ? 32'h8000_000B :
      timer_ready ? 32'h8000_0007 :
                    32'h8000_0003;
  
  assign irq_taken =
      irq_enable &&
      ~mret &&
      mstatus[MSTATUS_MIE] &&
      any_irq_ready;
      assign irq_pc     = {mtvec[31:2], 2'b00};
      assign mret_taken = mret;
      assign mret_pc    = mepc;

    always @(*) begin
        case (csr_addr)
            CSR_MSTATUS: csr_rdata = mstatus;
            CSR_MIE:     csr_rdata = mie;
            CSR_MTVEC:   csr_rdata = mtvec;
            CSR_MEPC:    csr_rdata = mepc;
            CSR_MCAUSE:  csr_rdata = mcause;
            CSR_MIP:     csr_rdata = mip;
            default:     csr_rdata = 32'b0;
        endcase
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            mstatus <= 32'b0;
            mie     <= 32'b0;
            mtvec   <= 32'b0;
            mepc    <= 32'b0;
            mcause  <= 32'b0;
            mip     <= 32'b0;
        end else begin
            if (irq_pending[IRQ_MTIMER])
                mip[IRQ_MTIMER] <= 1'b1;
            if (irq_pending[IRQ_MSOFT])
                mip[IRQ_MSOFT] <= 1'b1;
            else
                mip[IRQ_MSOFT] <= 1'b0;
            if (irq_pending[IRQ_MEXT])
                mip[IRQ_MEXT] <= 1'b1;
            else
                mip[IRQ_MEXT] <= 1'b0;
            
            if (csr_valid) begin
                case (csr_addr)
                    CSR_MSTATUS: mstatus <= apply_csr_cmd(mstatus, csr_wdata, csr_cmd);
                    CSR_MIE:     mie     <= apply_csr_cmd(mie, csr_wdata, csr_cmd);
                    CSR_MTVEC:   mtvec   <= apply_csr_cmd(mtvec, csr_wdata, csr_cmd);
                    CSR_MEPC:    mepc    <= apply_csr_cmd(mepc, csr_wdata, csr_cmd);
                    CSR_MCAUSE:  mcause  <= apply_csr_cmd(mcause, csr_wdata, csr_cmd);
                    CSR_MIP:     mip     <= apply_csr_cmd(mip, csr_wdata, csr_cmd);
                endcase
            end

            if (irq_taken) begin
                mepc <= trap_pc;
                mcause <= irq_cause;
                mstatus[MSTATUS_MPIE] <= mstatus[MSTATUS_MIE];
                mstatus[MSTATUS_MIE] <= 1'b0;
             if (ext_ready)
                mip[IRQ_MEXT] <= 1'b0;
            else if (timer_ready)
                mip[IRQ_MTIMER] <= 1'b0;
            else
                mip[IRQ_MSOFT] <= 1'b0;
            end else if (mret) begin
                mstatus[MSTATUS_MIE] <= mstatus[MSTATUS_MPIE];
                mstatus[MSTATUS_MPIE] <= 1'b1;
            end
        end
    end

endmodule
