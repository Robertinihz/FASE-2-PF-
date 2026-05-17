//modificado Fase 2
module DPTR (
    input clk,
    input [31:0] instruction,
    output [31:0] result,
    
    
    output Branch_out,
    output Zero_out,
    output [31:0] SignExt_out
);

    wire [5:0] op = instruction[31:26];
    wire [4:0] rs = instruction[25:21];
    wire [4:0] rt = instruction[20:16];
    wire [4:0] rd = instruction[15:11];
    wire [4:0] sh = instruction[10:6];
    wire [5:0] funct = instruction[5:0];
    wire [15:0] inmed = instruction[15:0]; 

    wire RegDst, ALUSrc, Branch; // NUEVAS
    wire memToReg, RegWrite, memToWrite, memToRead;
    wire [2:0] ALUOp;
    wire [3:0] ALUCtrl;

    wire aluException; // funciona como la señal "Zero" para el beq
    wire [31:0] readData1, readData2, aluResult;
    wire [31:0] sign_ext_out;
    wire [4:0]  write_reg_addr;
    wire [31:0] alu_b_in;
    wire [31:0] mem_data_out;
    wire [31:0] write_data_in;


    U_Control UC(
        .op(op), 
        .funct(funct), 
        .RegDst(RegDst), 
        .ALUSrc(ALUSrc), 
        .Branch(Branch), 
        .memToReg(memToReg), 
        .memToWrite(memToWrite), 
        .memToRead(memToRead), 
        .AluOP(ALUOp), 
        .RegWrite(RegWrite)
    );

    ALUControl ALUC(
        .fnc(funct), 
        .ALUOp(ALUOp), 
        .Sel(ALUCtrl)
    );

    // MUX RegDst fase2
    // decide si el registro destino es rt (0) o rd (1)
    Mux2_1_5 mux_regdst(
        .in0(rt), 
        .in1(rd), 
        .sel(RegDst), 
        .out(write_reg_addr)
    );

    SignExtend se(
        .in(inmed), 
        .out(sign_ext_out)
    );     // Convierte el inmediato de 16 bits a 32 bits

    Mux2_1_32 mux_alusrc(
        .in0(readData2), 
        .in1(sign_ext_out), 
        .sel(ALUSrc), 
        .out(alu_b_in)
    );     // Decide si la ALU usa readData2 (0) o el inmediato extendido (1)

    BancoReg BR(
        .clk(clk), 
        .RegWrite(RegWrite), 
        .rs(rs), 
        .rt(rt), 
        .rd(write_reg_addr),       
        .writeData(write_data_in), 
        .readData1(readData1), 
        .readData2(readData2)
    );

    ALU alu(
        .A(readData1), 
        .B(alu_b_in),              
        .shamt(sh), 
        .ALUCtrl(ALUCtrl), 
        .Result(aluResult), 
        .Exception(aluException)
    );


    Mem_D dmem(
        .clk(clk), 
        .MemWrite(memToWrite), 
        .dir(aluResult),           
        .DEntrada(readData2),      // dato a guardar (para sw)
        .DSalida(mem_data_out)     // dato extraído (para lw)
    );


    Mux2_1_32 mux_memtoreg(
        .in0(aluResult), 
        .in1(mem_data_out), 
        .sel(memToReg), 
        .out(write_data_in)
    );     // Decide si se guarda en el Banco de Registros el resultado ALU (0) o la Memoria (1)

    // Salida para monitorear en el testbench

    assign result = aluResult;
    assign Branch_out = Branch;
    assign Zero_out = (aluResult == 32'd0) ? 1'b1 : 1'b0; // Si la resta da 0, levanta la bandera Zero
    assign SignExt_out = sign_ext_out;
endmodule
