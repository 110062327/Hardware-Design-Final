module top(  
    input clk,
    input rst,
    inout wire PS2_DATA,
    inout wire PS2_CLK,
    output [3:0] vgaRed,
    output [3:0] vgaGreen,
    output [3:0] vgaBlue,
    output hsync,
    output vsync,
    output wire [6:0] display,
    output wire [3:0] digit,
    output wire [15:0] LED,
    
    input _volUP,     // BTNU: Vol up
    input _volDOWN,   // BTND: Vol down
    output audio_mclk, // master clock
    output audio_lrck, // left-right clock
    output audio_sck,  // serial clock
    output audio_sdin // serial audio data input
    
    );

    wire [11:0] data;
    wire [16:0] pixel_addr;
    wire [11:0] pixel;
    wire [11:0] pixel1;
    wire [11:0] pixel2;
    
    wire valid;
    wire [9:0] h_cnt; //640
    wire [9:0] v_cnt;  //480

    assign {vgaRed, vgaGreen, vgaBlue} = (valid==1'b1) ? pixel:12'h0;

    wire [511:0] key_down;
    wire [8:0] last_change;
    wire been_ready;
    integer key_num;

    KeyboardDecoder key_de (
        .key_down(key_down),
        .last_change(last_change),
        .key_valid(been_ready),
        .PS2_DATA(PS2_DATA),
        .PS2_CLK(PS2_CLK),
        .rst(rst),
        .clk(clk)
    );

assign  pixel_addr = ((h_cnt>>1)+320*(v_cnt>>1))% (76800);  //640*480 --> 320*240

wire clk_25MHz;
clock_divider #(27) cd(
    clk,
    clk_div
);
clock_divider_test clk_wiz_0_inst(
      .clk(clk),
      .clk1(clk_25MHz)
    );
    wire [1319:0] blocks;
    wire [143:0] nxt_block;
    mem_gen_0 mem_gen_0_inst(
      .clk(clk_25MHz),
      .rst(0),
      .pixel_addr(pixel_addr),
      .data(pixel1[11:0]),
      .blocks(blocks),
      .nxt_block(nxt_block)
    ); 
    blk_mem_gen_0 blk_mem_gen_0_inst(
      .clka(clk_25MHz),
      .wea(0),
      .addra(pixel_addr),
      .dina(data[11:0]),
      .douta(pixel2)
    ); 
    wire ended;
    assign pixel=(ended==1'b1)?pixel2:pixel1;

    vga_controller   vga_inst(
      .pclk(clk_25MHz),
      .reset(rst),
      .hsync(hsync),
      .vsync(vsync),
      .valid(valid),
      .h_cnt(h_cnt),
      .v_cnt(v_cnt)
    );
    wire score;
    wire [15:0] nums;
    wire ended;
    one_pulse one1 (clk,key_down[8'h23],right);//D
    one_pulse one2 (clk,key_down[8'h1C],left);//A
    one_pulse one3 (clk,key_down[8'h1B],drop);//s
    one_pulse one4 (clk,key_down[8'h6B],spin);//4
    counting cnt1(
        clk,
        rst,
        clk_div,
        blocks,
        nxt_block,
        right,
        left,
        drop,
        spin,
        score,
        nums,
        LED,
        ended

    );
    SevenSegment ss1(
        display,
        digit,
        nums,
        rst,
        clk
    );
    // Internal Signal
    wire [15:0] audio_in_left, audio_in_right;

    reg [11:0] ibeat;
    reg [11:0] next_ibeat;               // Beat counter
    reg [31:0] freqL, freqR;           // Raw frequency, produced by music module
    wire [21:0] freq_outL, freq_outR;    // Processed frequency, adapted to the clock rate of Basys3

    // clkDiv22
    wire clkDiv22;
    clock_divider #(.n(22)) clock_22(.clk(clk), .clk_div(clkDiv22));    // for audio


    wire tmp1,tmp2;
	wire vol_up1,vol_down1;
	
	debounce de_up(.clk(clk),.pb(_volUP),.pb_debounced(tmp1) );
	onepulse one_pulse_up(.clk(clk),.signal(tmp1),.op(vol_up1));
	debounce de_down(.clk(clk),.pb(_volDOWN),.pb_debounced(tmp2) );
	onepulse one_pulse_down(.clk(clk),.signal(tmp2),.op(vol_down1));


    always @(posedge clkDiv22,posedge rst) begin
        if (rst) begin
			ibeat <= 0;
		end else begin
            ibeat <= next_ibeat;
		end
    end
    
    reg soundeffect;
    always@*begin
        soundeffect=1'b0; 
    end

    always@*begin
        //next_ibeat=ibeat;
        if(soundeffect==1'b0)begin
            if(ibeat<511)next_ibeat =ibeat+1;
            else next_ibeat=0;
        end else begin
            next_ibeat=3'b101;
        end
        
    end

    wire en;
    assign en=1'b1;
    wire [31:0]demo_freqL;
    wire [31:0]demo_freqR;

    music_example music_00 (
        .ibeatNum(ibeat),
        .en(en),
        .toneL(demo_freqL),
        .toneR(demo_freqR)
    );

    assign freq_outL = 50000000 / demo_freqL;
    assign freq_outR = 50000000 / demo_freqR;

    
    reg [2:0]vol;
    reg [2:0]next_vol;
    always @(posedge clkDiv22,posedge rst) begin
        if(rst)begin
            vol<=3'b011;
        end
        else begin
            vol<=next_vol;
        end
    end

    always@*begin
        next_vol=vol;
        if(vol_up1 && vol<3'b101)next_vol=vol+1'b1;
        if(vol_down1 && vol>3'b001)next_vol=vol-1'b1;
    end
    
    note_gen noteGen_00(
        .clk(clk), 
        .rst(rst), 
        .volume(vol),
        .note_div_left(freq_outL), 
        .note_div_right(freq_outR), 
        .audio_left(audio_in_left),     // left sound audio
        .audio_right(audio_in_right)    // right sound audio
    );

    // Speaker controller
    speaker_control sc(
        .clk(clk), 
        .rst(rst), 
        .audio_in_left(audio_in_left),      // left channel audio data input
        .audio_in_right(audio_in_right),    // right channel audio data input
        .audio_mclk(audio_mclk),            // master clock
        .audio_lrck(audio_lrck),            // left-right clock
        .audio_sck(audio_sck),              // serial clock
        .audio_sdin(audio_sdin)             // serial audio data input
    );
endmodule
