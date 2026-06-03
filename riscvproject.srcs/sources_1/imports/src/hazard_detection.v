module hazard_unit(
    input        id_ex_mem_read,
    input  [4:0] id_ex_rd,
    input  [4:0] if_id_rs1,
    input  [4:0] if_id_rs2,
    input        jump_en,

    output       pc_write,
    output       if_id_write,
    output       id_ex_flush,
    output       if_id_flush
);

    wire load_use_hazard;

    assign load_use_hazard =
        id_ex_mem_read &&
        (id_ex_rd != 5'b0) &&
        ((id_ex_rd == if_id_rs1) || (id_ex_rd == if_id_rs2));

    assign pc_write    = ~load_use_hazard;
    assign if_id_write = ~load_use_hazard;

    assign id_ex_flush = load_use_hazard || jump_en;
    assign if_id_flush = jump_en;

endmodule