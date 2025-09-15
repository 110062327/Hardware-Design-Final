module mem_gen_0(
	input clk,
    input rst,
    input [16:0] pixel_addr,
    output reg [11:0] data,
    input [1319:0] blocks,
    input [143:0] nxt_block
);
wire[31:0] h;
wire[31:0] w;
wire[31:0] x;
wire[31:0] y;
wire[31:0] b;
wire[31:0] c;

assign h=pixel_addr/320;
assign w=pixel_addr%320;
assign x=h%20;
assign y=w%20;
assign b=(h/20)*10+(w/20);
assign c=((h-20)/20)*3+((w-240)/20);
always@*begin
	if((x<=3 || y<=3) && h<=223 && w<=203)begin
		data=12'h000;
	end else if(h<=223 && w<=203)begin
		data=blocks[12*(b) +: 12];
		//data=12'h0ff;
	end else begin
		data=12'hfff;
		if(h<100 && h>=20 && w<300 && w>=240 )begin
			data=nxt_block[12*(c) +: 12];
			//data=12'h00f;
		end
	end
end
/*always@*begin
    if(h<=100)data=12'h0f0;
    else data=12'hfff;
 end*/
endmodule

module counting(
	input clk,
	input rst,
	input clk_div,
    output reg [1319:0] blocks,
    output reg [143:0] nxt_block,
    input right,
    input left,
    input drop,
    input spin,
    output reg score,
    output reg [15:0] nums,
    output [15:0]LED,
    output reg ended
);
reg [6:0]nxt_block_choice;
reg [6:0]now_block_choice;
reg [11:0]nxt_block_colour;
reg [11:0]now_block_colour;
reg [6:0]random;
reg dropped;
reg [7:0]pos_x;
reg [7:0]pos_y;
//reg [7:0]last_pos_y;
always@(posedge clk_div)begin
    //last_pos_y<=pos_y;
    if(rst ||(dropped && !ended ))begin
	   now_block_choice<=nxt_block_choice;
	   now_block_colour<=nxt_block_colour;
	   nxt_block_choice<=random;
	  end
end

always@(posedge clk)begin
	random<=random+1;
	if(random==7'd6)random<=0;
end
integer i;
always@*begin
	for(i=0;i<=143;i=i+1)begin
		nxt_block[i]=1'b1;//white
	end
	if(nxt_block_choice==7'd0)begin//shape O,colour yellow
		nxt_block[11:0]=12'h0ff;
		nxt_block[23:12]=12'h0ff;
		nxt_block[47:36]=12'h0ff;
		nxt_block[59:48]=12'h0ff;
		nxt_block_colour=12'h0ff;
	end
	if(nxt_block_choice==7'd1)begin//shape I,colour blue
		nxt_block[11:0]=12'h00f;
		nxt_block[47:36]=12'h00f;
		nxt_block[83:72]=12'h00f;
		nxt_block[119:108]=12'h00f;
		nxt_block_colour=12'h00f;
	end
	if(nxt_block_choice==7'd2)begin//shape S,colour red
		nxt_block[23:12]=12'hf00;
		nxt_block[35:24]=12'hf00;
		nxt_block[47:36]=12'hf00;
		nxt_block[59:48]=12'hf00;
		nxt_block_colour=12'hf00;
	end
	if(nxt_block_choice==7'd3)begin//shape Z,colour green
		nxt_block[11:0]=12'h0f0;
		nxt_block[23:12]=12'h0f0;
		nxt_block[59:48]=12'h0f0;
		nxt_block[71:60]=12'h0f0;
		nxt_block_colour=12'h0f0;
	end
	if(nxt_block_choice==7'd4)begin//shape L,colour orange
		nxt_block[11:0]=12'h844;
		nxt_block[47:36]=12'h844;
		nxt_block[83:72]=12'h844;
		nxt_block[95:84]=12'h844;
		nxt_block_colour=12'h844;
	end
	if(nxt_block_choice==7'd5)begin//shape J,colour pink
		nxt_block[23:12]=12'h800;
		nxt_block[59:48]=12'h800;
		nxt_block[83:72]=12'h800;
		nxt_block[95:84]=12'h800;
		nxt_block_colour=12'h800;
	end
	if(nxt_block_choice==7'd6)begin//shape T,colour purple
		nxt_block[11:0]=12'h808;
		nxt_block[23:12]=12'h808;
		nxt_block[35:24]=12'h808;
		nxt_block[59:48]=12'h808;
		nxt_block_colour=12'h808;
	end
end



reg [1319:0] falling_blocks;
reg [1319:0] falling_blocks_try;
reg [1319:0] fallen_blocks;
integer j;
assign LED[0] =dropped;
reg ended_1;
reg ended_2;

always@*begin//detect drop
    dropped=0;
    ended_1=0;
	for(i=0;i<10;i=i+1)begin
	   for(j=0;j<10;j=j+1)begin
	       if(falling_blocks[12*(10*i+j) +: 12]!=12'b1111_1111_1111 && fallen_blocks[12*(10*i+j+10) +: 12]!=12'b1111_1111_1111)dropped=1;
	  end
    end
    for(i=0;i<10;i=i+1)begin
         if(falling_blocks[12*(100+i) +: 12]!=12'b1111_1111_1111 )dropped=1;
     end
     for(i=0;i<10;i=i+1)begin
         if(fallen_blocks[12*(i) +: 12]!=12'b1111_1111_1111 )ended_1=1;
     end
end
integer coll1;
integer coll2;
integer collision;
always@(posedge clk_div)begin
    coll1<=collision;
    coll2<=collision;
    if(coll1==1 && coll2==1 && collision==1)begin
        ended_2<=1;
    end else begin
        ended_2<=0;
    end
end
always@*begin
    if(ended_1==1 || ended_2==1)begin
        ended=1;
    end else begin
        ended=0;
    end
end

//control block position
reg [1:0]rotate;
wire [7:0]width;
always@(posedge clk_div )begin
	if(dropped || rst)begin
		pos_y<=8'd0;
	end else begin
		pos_y<=pos_y+1'd1;
	end
end
integer last_action;
always@(posedge clk)begin
	if(rst || (dropped && pos_y==8'd0))begin
		pos_x<=8'd0;
		rotate<=2'd0;
		last_action<=0;
	end else if(!dropped && !collision) begin
		if(left && pos_x!=8'd0)begin
			pos_x<=pos_x-1'd1;
		  last_action<=1;
		end else if(right && pos_x<8'd10-width)begin
			pos_x<=pos_x+1'd1;
		  last_action<=2;
		end else if(spin)begin
			rotate<=rotate+1'b1;
		  last_action<=3;
		end
	end else if(collision && !dropped)begin
	   last_action<=0;
	   if(last_action==1)pos_x<=pos_x+1'd1;
	   if(last_action==2)pos_x<=pos_x-1'd1;
	   if(last_action==3)rotate<=rotate-1'b1;
    end
	   
end
//add the fallen part and the falling part
wire [7:0] blk1;
wire [7:0] blk2;
wire [7:0] blk3;
wire [7:0] blk4;
always@*begin
	for(i=0;i<1320;i=i+1)begin
		falling_blocks_try[i]=1'b1;//white
	end
	falling_blocks_try[12*(blk1) +: 12]=now_block_colour;
	falling_blocks_try[12*(blk2) +: 12]=now_block_colour;
	falling_blocks_try[12*(blk3) +: 12]=now_block_colour;
	falling_blocks_try[12*(blk4) +: 12]=now_block_colour;
end
always@*begin
    collision=0;
    for(i=0;i<110;i=i+1)begin
        if(fallen_blocks[12*i+:12]!=12'b1111_1111_1111 && falling_blocks_try[12*i+:12]!=12'b1111_1111_1111)begin//find a collision after moving, cancel the move
             collision=1;
        end
    end
end
reg record;
always@(posedge clk)begin
    if(rst)record<=0;
    else if(collision)record<=1;
end
assign LED[14]=record;
assign LED[15]=collision;
always@(posedge clk)begin
    if(rst)begin
         for(i=0;i<1320;i=i+1)begin
	       falling_blocks[i]<=1'b1;
	   end
	end
    if(collision!=1)begin
        for(i=0;i<1320;i=i+1)begin
            falling_blocks[i]<=falling_blocks_try[i];
        end
    end
end
reg [1319:0] fallen_blocks_cnt;
//reg last_clk_div;
always@(posedge clk_div)begin
    //last_clk_div<=clk_div;
    if(dropped && !collision)begin
	   for(i=0;i<1320;i=i+1)begin
		  fallen_blocks[i]<=fallen_blocks[i] & falling_blocks[i];
	   end
	end else if(score) begin
	   for(i=0;i<1320;i=i+1)begin
		  fallen_blocks[i]<= fallen_blocks_cnt[i];
	   end
	end
	if(rst)begin
	   for(i=0;i<1320;i=i+1)begin
	       fallen_blocks[i]<=1'b1;
	   end
	end
end
integer fall_clk;
integer k;
integer l;
integer m;
integer deleting;
assign LED[13:7]=deleting;
always@(posedge clk_div)begin
    score<=1'b0;
    for(i=0;i<1320;i=i+1)begin
		 fallen_blocks_cnt[i]<=fallen_blocks[i];
	end
    fall_clk<=fall_clk+1'b1;
    if(pos_y==8'b0)begin
        fall_clk<=0;
        if(deleting!=100)begin
            for(i=10;i>0;i=i-1)begin
                if(i<=deleting)begin
                    for(l=0;l<10;l=l+1)begin
                        fallen_blocks_cnt[12*(10*i+l) +: 12]<= fallen_blocks[12*(10*i+l-10) +: 12];
                    end
                end
            end
            for(l=0;l<10;l=l+1)begin
                   fallen_blocks_cnt[12*(l) +: 12]<= 12'b1111_1111_1111;
            end
            score<=1'b1;
        end
    end
end
always@*begin
    deleting=100;
    for(k=0;k<=10;k=k+1)begin
            m=0;
             for(l=0;l<10;l=l+1)begin
                if(fallen_blocks[12*(10*k+l) +: 12]!=12'b1111_1111_1111 )m=m+1;
            end
            if(m==10)deleting=k;
        end
end
always@*begin
    if(!ended)begin
	   for(i=0;i<1320;i=i+1)begin
		  blocks[i]=fallen_blocks[i] & falling_blocks[i];
	   end
	end
end
moving_blocks moving1 (pos_x,pos_y,now_block_choice,rotate,blk1,blk2,blk3,blk4,width);
//slicing and score
integer score_int;
always@(posedge clk_div)begin
    if(rst)score_int<=0;
    else if(score)score_int<=score_int+1;
end
always@*begin
    nums[15:12]=score_int/1000;
    nums[11:8]=(score_int%1000)/100;
    nums[7:4]=(score_int%100)/10;
    nums[3:0]=(score_int%10)/1;
end
endmodule

module moving_blocks(
	input [7:0]x,
	input [7:0]y,
	input [6:0]piece,
	input [1:0]rotate,
	output reg [7:0] blk1,
	output reg [7:0] blk2,
	output reg [7:0] blk3,
	output reg [7:0] blk4,
	output reg [7:0] width
);
always@*begin
	if(piece==7'd0)begin
		if(rotate==2'd0)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+10;
			blk4=blk1+11;
			width=8'd2;
		end
		if(rotate==2'd1)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+10;
			blk4=blk1+11;
			width=8'd2;
		end
		if(rotate==2'd2)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+10;
			blk4=blk1+11;
			width=8'd2;
		end
		if(rotate==2'd3)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+10;
			blk4=blk1+11;
			width=8'd2;
		end
	end
	if(piece==7'd1)begin
		if(rotate==2'd0)begin
			blk1=10*y+x;
			blk2=blk1+10;
			blk3=blk1+20;
			blk4=blk1+30;
			width=8'd1;
		end
		if(rotate==2'd1)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+2;
			blk4=blk1+3;
			width=8'd4;
		end
		if(rotate==2'd2)begin
			blk1=10*y+x;
			blk2=blk1+10;
			blk3=blk1+20;
			blk4=blk1+30;
			width=8'd1;
		end
		if(rotate==2'd3)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+2;
			blk4=blk1+3;
			width=8'd4;
		end
	end
	if(piece==7'd2)begin
		if(rotate==2'd0)begin
			blk1=10*y+x+1;
			blk2=blk1+1;
			blk3=blk1+9;
			blk4=blk1+10;
			width=8'd3;
		end
		if(rotate==2'd1)begin
			blk1=10*y+x;
			blk2=blk1+10;
			blk3=blk1+11;
			blk4=blk1+21;
			width=8'd2;
		end
		if(rotate==2'd2)begin
			blk1=10*y+x+1;
			blk2=blk1+1;
			blk3=blk1+9;
			blk4=blk1+10;
			width=8'd3;
		end
		if(rotate==2'd3)begin
			blk1=10*y+x;
			blk2=blk1+10;
			blk3=blk1+11;
			blk4=blk1+21;
			width=8'd2;
		end
	end
	if(piece==7'd3)begin
		if(rotate==2'd0)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+11;
			blk4=blk1+12;
			width=8'd3;
		end
		if(rotate==2'd1)begin
			blk1=10*y+x+1;
			blk2=blk1+9;
			blk3=blk1+10;
			blk4=blk1+19;
			width=8'd2;
		end
		if(rotate==2'd2)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+11;
			blk4=blk1+12;
			width=8'd3;
		end
		if(rotate==2'd3)begin
			blk1=10*y+x+1;
			blk2=blk1+9;
			blk3=blk1+10;
			blk4=blk1+19;
			width=8'd2;
		end
	end
	if(piece==7'd4)begin
		if(rotate==2'd0)begin
			blk1=10*y+x;
			blk2=blk1+10;
			blk3=blk1+20;
			blk4=blk1+21;
			width=8'd2;
		end
		if(rotate==2'd1)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+2;
			blk4=blk1+10;
			width=8'd3;
		end
		if(rotate==2'd2)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+11;
			blk4=blk1+21;
			width=8'd2;
		end
		if(rotate==2'd3)begin
			blk1=10*y+x+2;
			blk2=blk1+8;
			blk3=blk1+9;
			blk4=blk1+10;
			width=8'd3;
		end
	end
	if(piece==7'd5)begin
		if(rotate==2'd0)begin
			blk1=10*y+x+1;
			blk2=blk1+10;
			blk3=blk1+19;
			blk4=blk1+20;
			width=8'd2;
		end
		if(rotate==2'd1)begin
			blk1=10*y+x;
			blk2=blk1+10;
			blk3=blk1+11;
			blk4=blk1+12;
			width=8'd3;
		end
		if(rotate==2'd2)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+10;
			blk4=blk1+20;
			width=8'd2;
		end
		if(rotate==2'd3)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+2;
			blk4=blk1+12;
			width=8'd3;
		end
	end
	if(piece==7'd6)begin
		if(rotate==2'd0)begin
			blk1=10*y+x;
			blk2=blk1+1;
			blk3=blk1+2;
			blk4=blk1+11;
			width=8'd3;
		end
		if(rotate==2'd1)begin
			blk1=10*y+x+1;
			blk2=blk1+9;
			blk3=blk1+10;
			blk4=blk1+20;
			width=8'd2;
		end
		if(rotate==2'd2)begin
			blk1=10*y+x+1;
			blk2=blk1+9;
			blk3=blk1+10;
			blk4=blk1+11;
			width=8'd3;
		end
		if(rotate==2'd3)begin
			blk1=10*y+x;
			blk2=blk1+10;
			blk3=blk1+11;
			blk4=blk1+20;
			width=8'd2;
		end
	end
end
endmodule


module SevenSegment(
	output reg [6:0] display,
	output reg [3:0] digit,
	input wire [15:0] nums,
	input wire rst,
	input wire clk
    );
    
    reg [15:0] clk_divider;
    reg [3:0] display_num;
    
    always @ (posedge clk, posedge rst) begin
    	if (rst) begin
    		clk_divider <= 15'b0;
    	end else begin
    		clk_divider <= clk_divider + 15'b1;
    	end
    end
    
    always @ (posedge clk_divider[15], posedge rst) begin
    	if (rst) begin
    		display_num <= 4'b0000;
    		digit <= 4'b1111;
    	end else begin
    		case (digit)
    			4'b1110 : begin
    					display_num <= nums[7:4];
    					digit <= 4'b1101;
    				end
    			4'b1101 : begin
						display_num <= nums[11:8];
						digit <= 4'b1011;
					end
    			4'b1011 : begin
						display_num <= nums[15:12];
						digit <= 4'b0111;
					end
    			4'b0111 : begin
						display_num <= nums[3:0];
						digit <= 4'b1110;
					end
    			default : begin
						display_num <= nums[3:0];
						digit <= 4'b1110;
					end				
    		endcase
    	end
    end
    
    always @ (*) begin
    	case (display_num)
    		0 : display = 7'b1000000;	//0000
			1 : display = 7'b1111001;   //0001                                                
			2 : display = 7'b0100100;   //0010                                                
			3 : display = 7'b0110000;   //0011                                             
			4 : display = 7'b0011001;   //0100                                               
			5 : display = 7'b0010010;   //0101                                               
			6 : display = 7'b0000010;   //0110
			7 : display = 7'b1111000;   //0111
			8 : display = 7'b0000000;   //1000
			9 : display = 7'b0010000;	//1001
			default : display = 7'b1111111;
    	endcase
    end
    
endmodule
