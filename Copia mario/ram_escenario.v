`timescale 1ns / 1ps

module ram_escenario (
    input  wire        clk,
    input  wire [4:0]  screen_tile_x, input  wire [3:0]  screen_tile_y, input  wire [7:0]  scroll_offset,
    output reg  [7:0]  chunk_id,      output reg         is_solid,
    input  wire [4:0]  col_tile_x,    input  wire [3:0]  col_tile_y,
    output reg         col_is_solid,  output reg  [7:0]  col_chunk_id,
    input  wire [4:0]  col2_tile_x,   input  wire [3:0]  col2_tile_y,
    output reg         col2_is_solid,
    input  wire        write_en,      input  wire [7:0]  write_abs_x,   input  wire [3:0]  write_y, input wire [7:0] write_id
);
    localparam MAP_W = 212;
    localparam MAP_H = 15;
    localparam [7:0] E=8'h00, BR=8'h01, QQ=8'h02, GR=8'h03, ST=8'h04, CA=8'h05, BU=8'h06, FPT=8'h07, FP=8'h08, FL=8'h09, TL=8'h0A, TR=8'h0B, PL=8'h0C, PR=8'h0D, UB=8'h0E, NL=8'h62, NC=8'h63, NR=8'h64, CS=8'h60, BsS=8'h61, BsL=8'h65, BsC=8'h66, BsR=8'h67, C_DT=8'h69, C_DB=8'h6A, C_WN=8'h6B, H_SL=8'h6C, H_SC=8'h6D, H_SR=8'h6E, H_FL=8'h6F, MT=8'd45, ML=8'd46, MR=8'd47, MC=8'd48, MD=8'd49;

    reg [7:0] M_A [0:MAP_H-1][0:MAP_W-1];
    reg [7:0] M_B [0:MAP_H-1][0:MAP_W-1];
    reg [7:0] M_C [0:MAP_H-1][0:MAP_W-1];
    reg [7:0] T_MAP [0:MAP_H-1][0:MAP_W-1];
    integer r, c, i;

    initial begin
        for (r=0; r<MAP_H; r=r+1) for (c=0; c<MAP_W; c=c+1) T_MAP[r][c] = (r>=13) ? GR : E;
        for (r=13; r<=14; r=r+1) begin
            T_MAP[r][69]=E; T_MAP[r][70]=E; T_MAP[r][86]=E; T_MAP[r][87]=E; T_MAP[r][88]=E; T_MAP[r][153]=E; T_MAP[r][154]=E;
        end
        for (i=0; i<MAP_W; i=i+48) begin
            if (i+40 < MAP_W) begin
                T_MAP[3][i+8]=CS; T_MAP[2][i+36]=CS; T_MAP[2][i+19]=NL; T_MAP[2][i+20]=NC; T_MAP[2][i+21]=NR;
                T_MAP[3][i+27]=NL; T_MAP[3][i+28]=NR;
                T_MAP[12][i+11]=BsS;
                T_MAP[12][i+23]=BsL; T_MAP[12][i+24]=BsC; T_MAP[12][i+25]=BsR;
                T_MAP[12][i+41]=BsL; T_MAP[12][i+42]=BsC; T_MAP[12][i+43]=BsR;
            end
        end

        T_MAP[10][2]=MT; T_MAP[11][1]=ML; T_MAP[11][2]=MD; T_MAP[11][3]=MR; T_MAP[12][0]=ML; T_MAP[12][1]=MC; T_MAP[12][2]=MC; T_MAP[12][3]=MC; T_MAP[12][4]=MR;
        T_MAP[11][16]=MT; T_MAP[12][15]=ML; T_MAP[12][16]=MC; T_MAP[12][17]=MR;
        T_MAP[10][50]=MT; T_MAP[11][49]=ML; T_MAP[11][50]=MD; T_MAP[11][51]=MR; T_MAP[12][48]=ML; T_MAP[12][49]=MC; T_MAP[12][50]=MC; T_MAP[12][51]=MC; T_MAP[12][52]=MR;
        T_MAP[11][64]=MT; T_MAP[12][63]=ML; T_MAP[12][64]=MC; T_MAP[12][65]=MR;

        T_MAP[11][28]=TL; T_MAP[11][29]=TR; T_MAP[12][28]=PL; T_MAP[12][29]=PR;
        T_MAP[10][38]=TL; T_MAP[10][39]=TR; T_MAP[11][38]=PL; T_MAP[11][39]=PR; T_MAP[12][38]=PL; T_MAP[12][39]=PR;
        T_MAP[9][46]=TL; T_MAP[9][47]=TR; T_MAP[10][46]=PL; T_MAP[10][47]=PR; T_MAP[11][46]=PL; T_MAP[11][47]=PR; T_MAP[12][46]=PL; T_MAP[12][47]=PR;
        T_MAP[9][57]=TL; T_MAP[9][58]=TR; T_MAP[10][57]=PL; T_MAP[10][58]=PR; T_MAP[11][57]=PL; T_MAP[11][58]=PR; T_MAP[12][57]=PL; T_MAP[12][58]=PR;
        T_MAP[11][163]=TL; T_MAP[11][164]=TR; T_MAP[12][163]=PL; T_MAP[12][164]=PR;
        T_MAP[11][179]=TL; T_MAP[11][180]=TR; T_MAP[12][179]=PL; T_MAP[12][180]=PR;
        
        T_MAP[9][16]=QQ; T_MAP[9][20]=BR; T_MAP[9][21]=QQ; T_MAP[9][22]=BR; T_MAP[9][23]=QQ; T_MAP[9][24]=BR;
        T_MAP[5][22]=QQ; T_MAP[9][77]=BR; T_MAP[9][78]=QQ; T_MAP[9][79]=BR;
        for(c=80; c<=87; c=c+1) T_MAP[5][c]=BR; 
        T_MAP[5][91]=BR; T_MAP[5][92]=BR; T_MAP[5][93]=BR; T_MAP[5][94]=QQ; T_MAP[9][94]=BR; T_MAP[9][100]=BR; T_MAP[9][101]=BR; 
        
        T_MAP[10][98]=MT; T_MAP[11][97]=ML; T_MAP[11][98]=MD; T_MAP[11][99]=MR; T_MAP[12][96]=ML; T_MAP[12][97]=MC; T_MAP[12][98]=MC; T_MAP[12][99]=MC; T_MAP[12][100]=MR; 
        
        T_MAP[9][106]=QQ; T_MAP[9][109]=QQ; T_MAP[5][109]=QQ; T_MAP[9][112]=QQ; T_MAP[9][118]=BR;
        T_MAP[11][111]=MT; T_MAP[12][110]=ML; T_MAP[12][111]=MC; T_MAP[12][112]=MR;
        
        T_MAP[5][121]=BR; T_MAP[5][122]=BR; T_MAP[5][123]=BR; T_MAP[5][128]=BR; T_MAP[5][129]=QQ; T_MAP[5][130]=QQ; T_MAP[5][131]=BR;
        T_MAP[9][129]=BR; T_MAP[9][130]=BR; T_MAP[9][168]=BR; T_MAP[9][169]=BR; T_MAP[9][170]=QQ; T_MAP[9][171]=BR;
        
        T_MAP[12][134]=ST; T_MAP[12][135]=ST; T_MAP[11][135]=ST; T_MAP[12][136]=ST; T_MAP[11][136]=ST; T_MAP[10][136]=ST;
        T_MAP[12][137]=ST; T_MAP[11][137]=ST; T_MAP[10][137]=ST; T_MAP[9][137]=ST; T_MAP[12][139]=BsR;
        T_MAP[12][140]=ST; T_MAP[11][140]=ST; T_MAP[10][140]=ST; T_MAP[9][140]=ST; T_MAP[12][141]=ST; T_MAP[11][141]=ST; T_MAP[10][141]=ST;
        T_MAP[12][142]=ST; T_MAP[11][142]=ST; T_MAP[12][143]=ST;

        T_MAP[11][145]=MT; T_MAP[12][144]=ML; T_MAP[12][145]=MC; T_MAP[12][146]=MR;

        T_MAP[12][148]=ST; T_MAP[12][149]=ST; T_MAP[11][149]=ST; T_MAP[12][150]=ST; T_MAP[11][150]=ST; T_MAP[10][150]=ST;
        T_MAP[12][151]=ST; T_MAP[11][151]=ST; T_MAP[10][151]=ST; T_MAP[9][151]=ST; T_MAP[12][152]=ST; T_MAP[11][152]=ST; T_MAP[10][152]=ST; T_MAP[9][152]=ST; 
        T_MAP[12][155]=ST; T_MAP[11][155]=ST; T_MAP[10][155]=ST; T_MAP[9][155]=ST; T_MAP[12][156]=ST; T_MAP[11][156]=ST; T_MAP[10][156]=ST;
        T_MAP[12][157]=ST; T_MAP[11][157]=ST; T_MAP[12][158]=ST; T_MAP[12][159]=BsR;

        T_MAP[11][161]=MT; T_MAP[12][160]=ML; T_MAP[12][161]=MC; T_MAP[12][162]=MR;

        T_MAP[12][181]=ST; T_MAP[12][182]=ST; T_MAP[11][182]=ST; T_MAP[12][183]=ST; T_MAP[11][183]=ST; T_MAP[10][183]=ST;
        T_MAP[12][184]=ST; T_MAP[11][184]=ST; T_MAP[10][184]=ST; T_MAP[9][184]=ST;
        T_MAP[12][185]=ST; T_MAP[11][185]=ST; T_MAP[10][185]=ST; T_MAP[9][185]=ST; T_MAP[8][185]=ST;
        T_MAP[12][186]=ST; T_MAP[11][186]=ST; T_MAP[10][186]=ST; T_MAP[9][186]=ST; T_MAP[8][186]=ST; T_MAP[7][186]=ST;
        T_MAP[12][187]=ST; T_MAP[11][187]=ST; T_MAP[10][187]=ST; T_MAP[9][187]=ST; T_MAP[8][187]=ST; T_MAP[7][187]=ST; T_MAP[6][187]=ST;
        T_MAP[12][188]=ST; T_MAP[11][188]=ST; T_MAP[10][188]=ST; T_MAP[9][188]=ST; T_MAP[8][188]=ST; T_MAP[7][188]=ST; T_MAP[6][188]=ST; T_MAP[5][188]=ST;
        T_MAP[12][189]=ST; T_MAP[11][189]=ST; T_MAP[10][189]=ST; T_MAP[9][189]=ST; T_MAP[8][189]=ST; T_MAP[7][189]=ST; T_MAP[6][189]=ST; T_MAP[5][189]=ST;

        T_MAP[10][194]=MT; T_MAP[11][193]=ML; T_MAP[11][194]=MD; T_MAP[11][195]=MR; T_MAP[12][192]=ML; T_MAP[12][193]=MC; T_MAP[12][194]=MC; T_MAP[12][195]=MC; T_MAP[12][196]=MR; 
        
        T_MAP[3][198]=FPT;
        for(r=4; r<=12; r=r+1) T_MAP[r][198]=FP;
        T_MAP[3][197]=FL;

        T_MAP[8][200]=8'd150; T_MAP[8][201]=8'd151; T_MAP[8][202]=8'd152; T_MAP[8][203]=8'd153; T_MAP[8][204]=8'd154;
        T_MAP[9][200]=8'd155; T_MAP[9][201]=8'd156; T_MAP[9][202]=8'd157; T_MAP[9][203]=8'd158; T_MAP[9][204]=8'd159;
        T_MAP[10][200]=8'd160; T_MAP[10][201]=8'd161; T_MAP[10][202]=8'd162; T_MAP[10][203]=8'd163; T_MAP[10][204]=8'd164;
        T_MAP[11][200]=8'd165; T_MAP[11][201]=8'd166; T_MAP[11][202]=8'd167; T_MAP[11][203]=8'd168; T_MAP[11][204]=8'd169;
        T_MAP[12][200]=8'd170; T_MAP[12][201]=8'd171; T_MAP[12][202]=8'd172; T_MAP[12][203]=8'd173; T_MAP[12][204]=8'd174;
        T_MAP[12][205]=BsR;

        for (r=0; r<MAP_H; r=r+1) begin
            for (c=0; c<MAP_W; c=c+1) begin
                M_A[r][c] = T_MAP[r][c];
                M_B[r][c] = T_MAP[r][c];
                M_C[r][c] = T_MAP[r][c];
            end
        end
    end

    wire [8:0] cA = {1'b0, scroll_offset} + {4'b0, screen_tile_x};
    wire [8:0] cB = {1'b0, scroll_offset} + {4'b0, col_tile_x};
    wire [8:0] cC = {1'b0, scroll_offset} + {4'b0, col2_tile_x};

    reg [7:0] tA, tB, tC;

    always @(posedge clk) begin
        if (write_en && write_abs_x < MAP_W && write_y < MAP_H) begin
            M_A[write_y][write_abs_x] <= write_id;
            M_B[write_y][write_abs_x] <= write_id;
            M_C[write_y][write_abs_x] <= write_id;
        end
        tA <= (cA >= MAP_W || screen_tile_y >= MAP_H) ? E : M_A[screen_tile_y][cA[7:0]];
        tB <= (cB >= MAP_W || col_tile_y >= MAP_H) ? E : M_B[col_tile_y][cB[7:0]];
        tC <= (cC >= MAP_W || col2_tile_y >= MAP_H) ? E : M_C[col2_tile_y][cC[7:0]];
    end

    always @(*) begin
        chunk_id = tA; col_chunk_id = tB;
        is_solid = (tA==BR||tA==QQ||tA==GR||tA==ST||tA==CA||tA==BU||tA==TL||tA==TR||tA==PL||tA==PR||tA==C_DT||tA==C_DB||tA==C_WN||tA==UB||tA==H_SL||tA==H_SC||tA==H_SR||tA==H_FL);
        col_is_solid = (tB==BR||tB==QQ||tB==GR||tB==ST||tB==CA||tB==BU||tB==TL||tB==TR||tB==PL||tB==PR||tB==C_DT||tB==C_DB||tB==C_WN||tB==UB||tB==H_SL||tB==H_SC||tB==H_SR||tB==H_FL);
        col2_is_solid = (tC==BR||tC==QQ||tC==GR||tC==ST||tC==CA||tC==BU||tC==TL||tC==TR||tC==PL||tC==PR||tC==C_DT||tC==C_DB||tC==C_WN||tC==UB||tC==H_SL||tC==H_SC||tC==H_SR||tC==H_FL);
    end
endmodule