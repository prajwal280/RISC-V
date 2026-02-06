`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12.01.2026 16:32:58
// Design Name: 
// Module Name: risc_v
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module risc_v(
    input clk
    );
    
    reg [31:0] pc, if_id_ir, if_id_npc, if_id_pc;
    reg [31:0] id_ex_ir,id_ex_pc, id_ex_npc, id_ex_a, id_ex_b, id_ex_imm;
    reg [2:0] id_ex_fmt , ex_mem_fmt , mem_wb_fmt;
    reg [31:0] ex_mem_ir , ex_mem_alu_out, ex_mem_b;
    reg [31:0] mem_wb_ir, mem_wb_alu_out, mem_wb_lmd;
    reg branch_cond, taken_branch;
    reg [31:0] mem [0:1023];
    reg [31:0] Reg [0:1023];
    
    parameter[2:0] R_TYPE = 000 ,I_TYPE = 001 , LOAD = 010 , STORE = 011 , BRANCH = 100 , J_TYPE = 101;
    parameter[2:0] ADD=3'h0, SUB=3'h0, XOR=3'h4, OR=3'h6, AND=3'h7, SLL=3'h1, SRL=3'h5, SRA=3'h5, SLT=3'h2, SLTU=3'h3; 
    parameter[2:0] BEQ = 3'h0 , BNE =3'h1 , BLT =3'h4 , BGE =3'h5 , BLTU =3'h6 , BGEU =3'h7 ;
    
    always@(posedge clk)begin //////IF STAGE
        if(branch_cond == 1)begin
                if_id_ir <= mem[ex_mem_alu_out];
                taken_branch <= 1'b1;
                if_id_pc  <= ex_mem_alu_out;
                if_id_npc <= ex_mem_alu_out + 4;
                pc <= ex_mem_alu_out + 4;
            end    
        else begin
                if_id_ir <= mem[pc];
                if_id_pc <= pc;
                if_id_npc <= pc+4;
                pc <= pc +4;
            end    
    end
    
    always@(posedge clk)begin /////ID STAGE
        id_ex_ir <= if_id_ir;
        id_ex_npc <= if_id_npc;
        id_ex_pc <= if_id_pc;
        case(if_id_ir[6:0])
            0110011 : //R-TYPE
                      begin
                         id_ex_a <= Reg[if_id_ir[19:15]];
                         id_ex_b <= Reg[if_id_ir[24:20]]; 
                         id_ex_fmt <= R_TYPE;
                      end
            0010011 : //I-TYPE
                      begin
                         id_ex_a <= Reg[if_id_ir[19:15]];
                         id_ex_imm <= {{20{if_id_ir[31]}},if_id_ir[31:20]};
                         id_ex_fmt <= I_TYPE;
                      end
            0000011 : //I-TYPE(LOAD)
                      begin
                         id_ex_a <= Reg[if_id_ir[19:15]];
                         id_ex_imm <= {{20{if_id_ir[31]}},if_id_ir[31:20]};
                         id_ex_fmt <= LOAD;
                      end 
            0100011 : //S-TYPE
                      begin
                         id_ex_a <= Reg[if_id_ir[19:15]];
                         id_ex_b <= Reg[if_id_ir[24:20]];
                         id_ex_imm <= {{20{if_id_ir[31]}},if_id_ir[31:25],if_id_ir[11:7]};
                         id_ex_fmt <= STORE;
                      end 
            1100011 : //B-TYPE
                      begin
                         id_ex_a <= Reg[if_id_ir[19:15]];
                         id_ex_b <= Reg[if_id_ir[24:20]];
                         id_ex_imm <= {{19{if_id_ir[31]}},if_id_ir[31],if_id_ir[7],if_id_ir[30:25],if_id_ir[11:8],1'b0};
                         id_ex_fmt <= BRANCH;
                      end 
            1101111 : //J-TYPE
                      begin
                         id_ex_imm <= {{11{if_id_ir[31]}},if_id_ir[31],if_id_ir[19:12],if_id_ir[20],if_id_ir[30:21],1'b0};
                         id_ex_fmt <= J_TYPE;
                      end    
                      
            default : begin
                         
                      end    
        endcase
    end
    
    always@(posedge clk)begin //////EX STAGE
        ex_mem_ir <= id_ex_ir;
        ex_mem_fmt <= id_ex_fmt;
        case(id_ex_fmt)
            R_TYPE :begin
                       case(id_ex_ir[14:12]) 
                            ADD | SUB : begin
                                           if(id_ex_ir[31:25] == 7'b0) 
                                              ex_mem_alu_out <= id_ex_a + id_ex_b;
                                           else 
                                              ex_mem_alu_out <= id_ex_a - id_ex_b;
                                        end
                            XOR :  ex_mem_alu_out <= id_ex_a ^ id_ex_b;
                            OR : ex_mem_alu_out <= id_ex_a | id_ex_b;
                            AND : ex_mem_alu_out <= id_ex_a & id_ex_b;
                            SLL : ex_mem_alu_out <= id_ex_a << id_ex_b;
                            SRL | SRA : begin 
                                            if(id_ex_ir[31:25] == 7'b0)
                                                ex_mem_alu_out <= id_ex_a >> id_ex_b;
                                            else
                                                ex_mem_alu_out <= id_ex_a >>> id_ex_b;
                                        end 
                            SLT : ex_mem_alu_out <= ($signed(id_ex_a) < $signed(id_ex_b))?1:0;      
                            SLTU : ex_mem_alu_out <= (id_ex_a < id_ex_b)?1:0;      
                            default : begin
                                      end   
                       endcase  
                    end
            I_TYPE :begin
                        case(id_ex_ir[14:12])
                            ADD : ex_mem_alu_out <= id_ex_a + id_ex_imm;
                            XOR : ex_mem_alu_out <= id_ex_a ^ id_ex_imm;
                            OR : ex_mem_alu_out <= id_ex_a | id_ex_imm;
                            AND : ex_mem_alu_out <= id_ex_a & id_ex_imm;
                            SLL : ex_mem_alu_out <= id_ex_a << id_ex_imm;
                            SRL | SRA : begin
                                            if(id_ex_ir[5:11] == 7'b0)ex_mem_alu_out <= id_ex_a >> id_ex_imm; 
                                            else ex_mem_alu_out <= id_ex_a >>> id_ex_imm;
                                        end
                            SLT : ex_mem_alu_out <= ($signed(id_ex_a) < $signed(id_ex_imm))?1:0;
                            SLTU : ex_mem_alu_out <= (id_ex_a < id_ex_imm)?1:0;    
                        endcase     
                   end
            LOAD | STORE :ex_mem_alu_out <= id_ex_a + id_ex_imm;
//            STORE :begin
                         
//                    end     
            BRANCH :begin
                        case(id_ex_ir[14:12])
                            BEQ :begin
                                     branch_cond <= (id_ex_a == id_ex_b)?1:0;
                                     ex_mem_alu_out <= id_ex_pc  + id_ex_imm;
                                 end
                            BNE : begin
                                    branch_cond <= (id_ex_a != id_ex_b)?1:0;
                                    ex_mem_alu_out <= id_ex_pc + id_ex_imm;
                                  end
                            BLT : begin
                                     branch_cond <= ($signed(id_ex_a) < $signed(id_ex_b))?1:0;
                                     ex_mem_alu_out <= id_ex_pc + id_ex_imm;
                                  end   
                            BGE : begin 
                                     branch_cond <= ($signed(id_ex_a) >= $signed(id_ex_b))?1:0;
                                     ex_mem_alu_out <= id_ex_pc + id_ex_imm;
                                  end   
                            BLTU : begin 
                                     branch_cond <= (id_ex_a < id_ex_b)?1:0;
                                     ex_mem_alu_out <= id_ex_pc + id_ex_imm;
                                   end
                            BGEU : begin
                                     branch_cond <= (id_ex_a >= id_ex_b)?1:0;
                                     ex_mem_alu_out <= id_ex_pc + id_ex_imm;
                                   end
                            default : begin end 
                        endcase
                              
                    end 
            J_TYPE :begin
                         
                    end 
            default : begin end       
                       
        endcase
    end
    
endmodule
