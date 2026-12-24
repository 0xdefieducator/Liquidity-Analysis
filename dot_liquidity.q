//-------------------------------------------------------------------------------------------------------------------------------------------------------------
//----      DOT ANALYSIS
//-------------------------------------------------------------------------------------------------------------------------------------------------------------

// CREATE A TABLE FROM QUOTE
 CREATETABLE:{[S;E;SD;ED;N]
  days:(ED-SD);
  A1:`et xasc select first et, first ex, first bbid, first bask, first ap, first av, first bp, first bv, first bavol, first bbvol by sym, et.date, N xbar et.minute from quote where date within (SD;(SD+floor(days * 0.25)-1)), sym=S, ex=E;
  A2:`et xasc select first et, first ex, first bbid, first bask, first ap, first av, first bp, first bv, first bavol, first bbvol by sym, et.date, N xbar et.minute from quote where date within ((SD + floor(days * 0.25));(SD + floor(days * 0.50)-1)), sym=S, ex=E;
  B: A1, A2;
  A1:(); A2:(); .Q.gc[];
  A3:`et xasc select first et, first ex, first bbid, first bask, first ap, first av, first bp, first bv, first bavol, first bbvol by sym, et.date, N xbar et.minute from quote where date within (SD+floor(days*0.50);SD+floor(days * 0.75)-1), sym=S, ex=E;
  C: B, A3;
  A3:(); B:(); .Q.gc[];
  A4:`et xasc select first et, first ex, first bbid, first bask, first ap, first av, first bp, first bv, first bavol, first bbvol by sym, et.date, N xbar et.minute from quote where date within (SD+floor(days * 0.75);SD+days), sym=S, ex=E;
  D: C, A4;
  A3:(); C:(); .Q.gc[];
  D
 };

DOTUSDT_OKX: CREATETABLE[`DOTUSDT;`OKX;2024.05.10;.z.d-2;10];
DOTUSDT_GATE: CREATETABLE[`DOTUSDT;`GATEIO;2024.05.10;.z.d-2;10];
DOTUSDT_KUCOIN: CREATETABLE[`DOTUSDT;`KUCOIN;2024.05.10;.z.d-2;10];
DOTUSDT_CC: CREATETABLE[`DOTUSDT;`CRYPTOCOM;2024.05.10;.z.d-2;10];
DOTUSD_CC: CREATETABLE[`DOTUSD;`CRYPTOCOM;2024.05.10;.z.d-2;10];

H: hopen 7002;
DOTUSDT_CC: H "DOTUSDT_CC";
DOTUSD_CC: H "DOTUSD_CC";
hclose H;

depthfunction:{[T1;SD;ED;S;E;D1;D2;n]
 A:`et xasc select from T1 where date within (SD;ED), sym=S, ex=E;
 A: update midprice: ((bask+bbid)%2), depth:(bavol+bbvol)%2 from A;

 //Take only those volumes where the price is within x% range of midprice
 B: select date, sym, ex, et, midprice, depth,
  filteredbp: @'[bp;vecsbid],
  filteredbv: @'[bv;vecsbid],
  filteredap: @'[ap;vecsask],
  filteredav: @'[av;vecsask]
  from update
        vecsbid: {[a;b;c] :where raze[a] within(b;c)}'[bp;midprice*(1-D1); midprice],
        vecsask: {[a;b;c] :where raze[a] within(b;c)}'[ap;midprice; midprice*(1+D1)]
  from A;

 C: select date, sym, ex, et, midprice,
  filteredbp2: @'[bp;vecsbid2],
  filteredbv2: @'[bv;vecsbid2],
  filteredap2: @'[ap;vecsask2],
  filteredav2: @'[av;vecsask2]
  from update
        vecsbid2: {[a;b;c] :where raze[a] within(b;c)}'[bp;midprice*(1-D2); midprice],
        vecsask2: {[a;b;c] :where raze[a] within(b;c)}'[ap;midprice; midprice*(1+D2)]
  from A;

 //Take the sums of bids and asks for the first depth band
 B: update bidDepth: sum each filteredbv, askDepth: sum each filteredav from B;
 B: update totalDepth: bidDepth+askDepth from B;

  //Take the sums of bids and asks for the second depth band
 C: update bidDepth: sum each filteredbv2, askDepth: sum each filteredav2 from C;
 C: update totalDepth: bidDepth+askDepth from C;

 //Aggregate daily depth in base-asset units
 E: select med_depth:med depth,  avg1depthBASE: avg totalDepth by date, sym, ex from B;
 F: select avg2depthBASE: avg totalDepth by date, sym, ex from C;
 G: E lj F;
  select date, MAmed_depth: mavg[n;med_depth], MAavg05depthBASE: mavg[n;avg1depthBASE], MAavg1depthBASE: mavg[n;avg2depthBASE] from G
}

DOT_OKX_depth: depthfunction[DOTUSDT_OKX;2024.05.10;.z.d-2;`DOTUSDT;`OKX;0.005;0.01;15]
DOT_GATEIO_depth: depthfunction[DOTUSDT_GATE;2024.05.10;.z.d-2;`DOTUSDT;`GATEIO;0.005;0.01;15]
DOT_KUCOIN_depth: depthfunction[DOTUSDT_KUCOIN;2024.05.10;.z.d-2;`DOTUSDT;`KUCOIN;0.005;0.01;15]
DOTUSDT_CC_depth: depthfunction[DOTUSDT_CC;2024.05.10;.z.d-2;`DOTUSDT;`CRYPTOCOM;0.005;0.01;15]
DOTUSD_CC_depth: depthfunction[DOTUSD_CC;2024.05.10;.z.d-2;`DOTUSD;`CRYPTOCOM;0.005;0.01;15]

DOT_TOB:{
 A: select date, okx: MAmed_depth from DOT_OKX_depth;
 A: 1!A;
 B: select date, ccdotusdt: MAmed_depth from DOTUSDT_CC_depth;
 B: 1!B;
 C: select date, ccdotusd: MAmed_depth from DOTUSD_CC_depth;
 C: 1!C;
 D: select date, kucoin: MAmed_depth from DOT_KUCOIN_depth;
 D: 1!D;
 E: select date, gateio: MAmed_depth from DOT_GATEIO_depth;
 E: 1!E;
 F: A lj B lj C lj D lj E;
 F
}[]

DOT_05pct:{
 A: select date, okx: MAavg05depthBASE from DOT_OKX_depth;
 A: 1!A;
 B: select date, ccdotusdt: MAavg05depthBASE from DOTUSDT_CC_depth;
 B: 1!B;
 C: select date, ccdotusd: MAavg05depthBASE from DOTUSD_CC_depth;
 C: 1!C;
 D: select date, kucoin: MAavg05depthBASE from DOT_KUCOIN_depth;
 D: 1!D;
 E: select date, gateio: MAavg05depthBASE from DOT_GATEIO_depth;
 E: 1!E;
 F: A lj B lj C lj D lj E;
 F
}[]

DOT_1pct:{
 A: select date, okx: MAavg1depthBASE from DOT_OKX_depth;
 A: 1!A;
 B: select date, ccdotusdt: MAavg1depthBASE from DOTUSDT_CC_depth;
 B: 1!B;
 C: select date, ccdotusd: MAavg1depthBASE from DOTUSD_CC_depth;
 C: 1!C;
 D: select date, kucoin: MAavg1depthBASE from DOT_KUCOIN_depth;
 D: 1!D;
 E: select date, gateio: MAavg1depthBASE from DOT_GATEIO_depth;
 E: 1!E;
 F: A lj B lj C lj D lj E;
 F
}[]

//-------------------------------------------------------------------------------------------------------------------------------------------------------------------
//----      SLIPPAGE FUNCTION   (y-axis is in % and AMOUNT is in quote currency)
//-------------------------------------------------------------------------------------------------------------------------------------------------------------------

fn.bidaskslippage:{[T1;x;n]
// load function 1
 fn.trade.slip:{[TARG;VOL;PRICE]
  TARG: TARG % first[PRICE];
  if[TARG>sum[VOL];:0n];
  // adjust volumes
  A: VOL[til 1+first where sums[VOL]>=TARG];
  A[-1+count[A]]+:TARG-sum[A];
  // does not need to be a table; done for simplicity.
  slippage:  -[ ;first[PRICE]] exec wavg[vol;price] from ([] vol: A; price: count[A]#PRICE);
  :abs 100*(slippage%first[PRICE]);
 };

// load function 2
 fn.BidAskslip: {[AAA;AMOUNT;sym]
  B: select sym,date,minute, ex, bbid, bask, bidslip: fn.trade.slip[AMOUNT;;]'[bv;bp], askslip: fn.trade.slip[AMOUNT;;]'[av;ap], bidbook: sum each bv, askbook: sum each av, levelask: count each av, levelbid: count each bv from AAA;
  B: update slippage: ((bidslip+askslip)%2) from B;
  B: flip ({[x;y;z] :$[`; ] $[x in y;string[z],string[x];string[x]]} [;`bbid`bask`bidslip`askslip`bidbook`askbook`levelask`levelbid`slippage;sym] each cols[B])!value flip B;
  B
 };

 // calculate bid & ask slippage for amount x and iterate (2X, 3X, 4X, 10X)
 A1: fn.BidAskslip[T1;x;`slip1];
 A2: fn.BidAskslip[T1;2*x;`slip2];
 A3: fn.BidAskslip[T1;3*x;`slip3];
 A5: fn.BidAskslip[T1;4*x;`slip5];
 A10: fn.BidAskslip[T1;10*x;`slip10];

 //create a stub table with same timeframe as MOTHERTABLE
 SD:2024.05.10;
 ED:.z.d-2;
 stub: {[SD;ED] x: 1+(ED-SD); y: raze {[SD;x;t] ((`date$SD)+x)+t}[SD;;00:00+(10*til 144)] each til x; :([] date: (`date$y); minute: (`minute$y))}[SD;ED];
 stub: lj[stub; `date`minute xkey delete sym from A1];
 stub: lj[stub; `date`minute xkey delete sym from A2];
 stub: lj[stub; `date`minute xkey delete sym from A3];
 stub: lj[stub; `date`minute xkey delete sym from A5];
 stub: lj[stub; `date`minute xkey delete sym from A10];
 MA: (n*1440);
 stub: update ts: date+minute from stub;
 stub: update slippage_1x: mavg [MA;slip1slippage], slippage_2x: mavg [MA;slip2slippage], slippage_3x: mavg [MA;slip3slippage], slippage_5x: mavg [MA;slip5slippage], slippage_10x:mavg [MA;slip10slippage] from select from stub;
 select date, slippage_1x, slippage_2x, slippage_3x, slippage_5x, slippage_10x from select first date, avg[slippage_1x], avg[slippage_2x], avg[slippage_3x], avg[slippage_5x], avg[slippage_10x] by 0D00:12:00 xbar ts from stub where date >SD
}

// 25000 50000 75000 100000 250000f
DOTUSDT_OKX_slippage1:fn.bidaskslippage[DOTUSDT_OKX;25000f;10]
DOTUSDT_GATE_slippage1: fn.bidaskslippage[DOTUSDT_GATE;25000f;10]
DOTUSDT_KUCOIN_slippage1: fn.bidaskslippage[DOTUSDT_KUCOIN;25000f;10]
DOTUSDT_CC_slippage1: fn.bidaskslippage[DOTUSDT_CC;25000f;10]
DOTUSD_CC_slippage1: fn.bidaskslippage[DOTUSD_CC;25000f;10]

//-------------------------------------------------------------------------------------------------------------------------------------------------------------------
// These comparisons use the earlier DOT*_slippage tables from the analysis session.
dot_5kslippage:{
 A: select okx: avg[slippage_2x] by date from DOTUSDT_OKX_slippage;
 B: select cc1: avg[slippage_2x] by date from DOTUSDT_CC_slippage;
 C: select cc2: avg[slippage_2x] by date from DOTUSD_CC_slippage;
 D: select kucoin: avg[slippage_2x] by date from DOTUSDT_KUCOIN_slippage;
 F: select gateio: avg[slippage_2x] by date from DOTUSDT_GATE_slippage;
 E: A lj B lj C lj D lj F;
 E
}[]

dot_10kslippage:{
 A: select okx: avg[slippage_5x] by date from DOTUSDT_OKX_slippage;
 B: select cc1: avg[slippage_5x] by date from DOTUSDT_CC_slippage;
 C: select cc2: avg[slippage_5x] by date from DOTUSD_CC_slippage;
 D: select kucoin: avg[slippage_5x] by date from DOTUSDT_KUCOIN_slippage;
 F: select gateio: avg[slippage_5x] by date from DOTUSDT_GATE_slippage;
 E: A lj B lj C lj D lj F;
 E
}[]

dot_25kslippage:{
 A: select okx: avg[slippage_10x] by date from DOTUSDT_OKX_slippage;
 B: select cc1: avg[slippage_10x] by date from DOTUSDT_CC_slippage;
 C: select cc2: avg[slippage_10x] by date from DOTUSD_CC_slippage;
 D: select kucoin: avg[slippage_10x] by date from DOTUSDT_KUCOIN_slippage;
 F: select gateio: avg[slippage_10x] by date from DOTUSDT_GATE_slippage;
 E: A lj B lj C lj D lj F;
 E
}[]

// 25000 50000 75000 100000 250000f

dot_50kslippage:{
 A: select okx: avg[slippage_2x] by date from DOTUSDT_OKX_slippage1;
 B: select cc1: avg[slippage_2x] by date from DOTUSDT_CC_slippage1;
 C: select cc2: avg[slippage_2x] by date from DOTUSD_CC_slippage1;
 D: select kucoin: avg[slippage_2x] by date from DOTUSDT_KUCOIN_slippage1;
 F: select gateio: avg[slippage_2x] by date from DOTUSDT_GATE_slippage1;
 E: A lj B lj C lj D lj F;
 E
}[]

dot_75kslippage:{
 A: select okx: avg[slippage_3x] by date from DOTUSDT_OKX_slippage1;
 B: select cc1: avg[slippage_3x] by date from DOTUSDT_CC_slippage1;
 C: select cc2: avg[slippage_3x] by date from DOTUSD_CC_slippage1;
 D: select kucoin: avg[slippage_3x] by date from DOTUSDT_KUCOIN_slippage1;
 F: select gateio: avg[slippage_3x] by date from DOTUSDT_GATE_slippage1;
 E: A lj B lj C lj D lj F;
 E
}[]

dot_100kslippage:{
 A: select okx: avg[slippage_5x] by date from DOTUSDT_OKX_slippage1;
 B: select cc1: avg[slippage_5x] by date from DOTUSDT_CC_slippage1;
 C: select cc2: avg[slippage_5x] by date from DOTUSD_CC_slippage1;
 D: select kucoin: avg[slippage_5x] by date from DOTUSDT_KUCOIN_slippage1;
 F: select gateio: avg[slippage_5x] by date from DOTUSDT_GATE_slippage1;
 E: A lj B lj C lj D lj F;
 E
}[]

// AVG TRADE & SWEEP SIZES
// Trade-count and sweep-size comparisons require the existing DOTsweeps table.
DOT_tradect:{
 A: select date, okx: tradeCt from DOTsweeps where ex=`OKX;
 A: 1!A;
 B: select date, ccdotusdt: tradeCt from DOTsweeps where sym=`DOTUSDT, ex=`CRYPTOCOM;
 B: 1!B;
 C: select date, ccdotusd: tradeCt from DOTsweeps where sym=`DOTUSD, ex=`CRYPTOCOM;
 C: 1!C;
 D: select date, kucoin: tradeCt from DOTsweeps where ex=`KUCOIN;
 D: 1!D;
 E: select date, gateio: tradeCt from DOTsweeps where ex=`GATEIO;
 E: 1!E;
 F: select date, bybit: tradeCt from DOTsweeps where ex=`BYBIT;
 F: 1!F;
 G: A lj B lj C lj D lj E lj F;
 G
}[]

select date, mavg [10;okx], mavg [10;ccdotusdt], mavg [10;ccdotusd], mavg [10;kucoin],  mavg [10;gateio], mavg [10;bybit] from DOT_tradect

DOT_sweepSize95Pct:{
 A: select date, okx: sweepSize95Pct from DOTsweeps where ex=`OKX;
 A: 1!A;
 B: select date, ccdotusdt: sweepSize95Pct from DOTsweeps where sym=`DOTUSDT, ex=`CRYPTOCOM;
 B: 1!B;
 C: select date, ccdotusd: sweepSize95Pct from DOTsweeps where sym=`DOTUSD, ex=`CRYPTOCOM;
 C: 1!C;
 D: select date, gateio: sweepSize95Pct from DOTsweeps where ex=`GATEIO;
 D: 1!D;
 E: select date, bybit: sweepSize95Pct from DOTsweeps where ex=`BYBIT;
 E: 1!E;
 F: select date, kucoin: sweepSize95Pct from DOTsweeps where ex=`KUCOIN;
 F: 1!F;
 G: A lj B lj C lj D lj E lj F;
 G
}[]

select date, mavg [10;okx], mavg [10;ccdotusdt], mavg [10;ccdotusd],  mavg [10;gateio], mavg [10;bybit], mavg [10;kucoin] from DOT_sweepSize95Pct

td: select date, sym, ts, ex, pt, tv, side from trade where date within (2024.05.10;.z.d-2), sym in (`DOTUSDT`DOTUSD), ex in (`GATEIO`BYBIT`OKX`CRYPTOCOM`KUCOIN);
td1: select avg pt, sum tv, last side by ts, sym, ex from td;
td1: update volusd: pt*tv from td1;
td2:select med_volume: med volusd, avg_volume:avg volusd, max_vol:max volusd by sym, ex, ts.date from td1;

DOT_medvol:{
 A: select date, okx: med_volume from td2 where ex=`OKX;
 A: 1!A;
 B: select date, ccdotusdt: med_volume from td2 where sym=`DOTUSDT, ex=`CRYPTOCOM;
 B: 1!B;
 C: select date, ccdotusd: med_volume from td2 where sym=`DOTUSD, ex=`CRYPTOCOM;
 C: 1!C;
 D: select date, gateio: med_volume from td2 where ex=`GATEIO;
 D: 1!D;
 E: select date, bybit: med_volume from td2 where ex=`BYBIT;
 E: 1!E;
 F: select date, kucoin: med_volume from td2 where ex=`KUCOIN;
 F: 1!F;
 G: A lj B lj C lj D lj E lj F;
 G
}[]

DOT_avgvol:{
 A: select date, okx: avg_volume from td2 where ex=`OKX;
 A: 1!A;
 B: select date, ccdotusdt: avg_volume from td2 where sym=`DOTUSDT, ex=`CRYPTOCOM;
 B: 1!B;
 C: select date, ccdotusd: avg_volume from td2 where sym=`DOTUSD, ex=`CRYPTOCOM;
 C: 1!C;
 D: select date, gateio: avg_volume from td2 where ex=`GATEIO;
 D: 1!D;
 E: select date, bybit: avg_volume from td2 where ex=`BYBIT;
 E: 1!E;
 F: select date, kucoin: avg_volume from td2 where ex=`KUCOIN;
 F: 1!F;
 G: A lj B lj C lj D lj E lj F;
 G
}[]

DOT_maxvol:{
 A: select date, okx: max_vol from td2 where ex=`OKX;
 A: 1!A;
 B: select date, ccdotusdt: max_vol from td2 where sym=`DOTUSDT, ex=`CRYPTOCOM;
 B: 1!B;
 C: select date, ccdotusd: max_vol from td2 where sym=`DOTUSD, ex=`CRYPTOCOM;
 C: 1!C;
 D: select date, gateio: max_vol from td2 where ex=`GATEIO;
 D: 1!D;
 E: select date, bybit: max_vol from td2 where ex=`BYBIT;
 E: 1!E;
 F: select date, kucoin: max_vol from td2 where ex=`KUCOIN;
 F: 1!F;
 G: A lj B lj C lj D lj E lj F;
 G
}[]

select date, mavg [10;okx], mavg [10;ccdotusdt], mavg [10;ccdotusd],  mavg [10;gateio], mavg [10;bybit], mavg [10;kucoin] from DOT_medvol
select date, mavg [10;okx], mavg [10;ccdotusdt], mavg [10;ccdotusd],  mavg [10;gateio], mavg [10;bybit], mavg [10;kucoin] from DOT_avgvol
select date, mavg [10;okx], mavg [10;ccdotusdt], mavg [10;ccdotusd],  mavg [10;gateio], mavg [10;bybit], mavg [10;kucoin] from DOT_maxvol

//-------------------------------------------------------------------------------------------------------------------------------------------------------------------
//----      SPREADS
//-------------------------------------------------------------------------------------------------------------------------------------------------------------------
// Reuse the quote tables created above (timestamp column: et).
// Spread calculations therefore use the same sampled books as depth and slippage.
// The report's spread figures used one-minute samples; the current setup uses ten-minute samples.

//assigning two variables to floating point number 2.0
 VOL:2f; VOLD:2f;
// depth weighted price of bids/asks
 wpx:{[sym;side;vols;ps]
    VOL: VOLD ^ MAP@sym;
    x: $[0~count x: where[VOL >=vols];0;x];
    : wavg[vols[x];ps[x]];
 };

// for gateio & okx
x:5000f
y:10000f
z:15000f
n:30

// DOTUSDT OKX

 A: DOTUSDT_OKX; //T1;
 MAP:(`DOTUSDT`DOTUSDT)!(x;x);
 A: update wbpx_X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 MAP:(`DOTUSDT`DOTUSDT)!(y;y);
 A: update wbpx_2X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_2X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 MAP:(`DOTUSDT`DOTUSDT)!(z;z);
 A: update wbpx_3X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_3X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 // calculate bid-ask spreads for tob, amount Y, 2Y, 5Y
 A: update spread_tob: (bask - bbid), spread_X: (wapx_X - wbpx_X), spread_2X: (wapx_2X - wbpx_2X), spread_3X: (wapx_3X - wbpx_3X) from A;
 // calculate bid-ask spreads in percent terms for tob, amount Y, 2Y, 5Y
 A: update spread_tob_pct: spread_tob % bbid, spread_X_pct: spread_X % bbid, spread_2X_pct: spread_2X % bbid, spread_3X_pct: spread_3X % bbid from A;
 // median percentage spreads by date, sym, ex
 B: select med spread_tob_pct, med spread_X_pct, med spread_2X_pct, med spread_3X_pct by et.date from A;
 A:(); .Q.gc[];
 B: update spread_tob_pct:n mavg spread_tob_pct, spread_X_pct: n mavg spread_X_pct, spread_2X_pct: n mavg spread_2X_pct, spread_3X_pct: n mavg spread_3X_pct from B;
 B
 DOTokxspread: B

 // DOTUSDT GATEIO

 A: DOTUSDT_GATE; //T1;
 MAP:(`DOTUSDT`DOTUSDT)!(x;x);
 A: update wbpx_X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 MAP:(`DOTUSDT`DOTUSDT)!(y;y);
 A: update wbpx_2X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_2X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 MAP:(`DOTUSDT`DOTUSDT)!(z;z);
 A: update wbpx_3X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_3X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 // calculate bid-ask spreads for tob, amount Y, 2Y, 5Y
 A: update spread_tob: (bask - bbid), spread_X: (wapx_X - wbpx_X), spread_2X: (wapx_2X - wbpx_2X), spread_3X: (wapx_3X - wbpx_3X) from A;
 // calculate bid-ask spreads in percent terms for tob, amount Y, 2Y, 5Y
 A: update spread_tob_pct: spread_tob % bbid, spread_X_pct: spread_X % bbid, spread_2X_pct: spread_2X % bbid, spread_3X_pct: spread_3X % bbid from A;
 // median percentage spreads by date, sym, ex
 B: select med spread_tob_pct, med spread_X_pct, med spread_2X_pct, med spread_3X_pct by et.date from A;
 B: update spread_tob_pct:n mavg spread_tob_pct, spread_X_pct: n mavg spread_X_pct, spread_2X_pct: n mavg spread_2X_pct, spread_3X_pct: n mavg spread_3X_pct from B;
 B
 DOTgateiospread: B

// for kucoin & cryptocom
// because the avg vol is  much lower
x:5000f
y:10000f
z:15000f
n:30

 // DOTUSDT KUCOIN

 A: DOTUSDT_KUCOIN; //T1;
 MAP:(`DOTUSDT`DOTUSDT)!(x;x);
 A: update wbpx_X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 MAP:(`DOTUSDT`DOTUSDT)!(y;y);
 A: update wbpx_2X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_2X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 MAP:(`DOTUSDT`DOTUSDT)!(z;z);
 A: update wbpx_3X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_3X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 // calculate bid-ask spreads for tob, amount Y, 2Y, 5Y
 A: update spread_tob: (bask - bbid), spread_X: (wapx_X - wbpx_X), spread_2X: (wapx_2X - wbpx_2X), spread_3X: (wapx_3X - wbpx_3X) from A;
 // calculate bid-ask spreads in percent terms for tob, amount Y, 2Y, 5Y
 A: update spread_tob_pct: spread_tob % bbid, spread_X_pct: spread_X % bbid, spread_2X_pct: spread_2X % bbid, spread_3X_pct: spread_3X % bbid from A;
 // median percentage spreads by date, sym, ex
 B: select med spread_tob_pct, med spread_X_pct, med spread_2X_pct, med spread_3X_pct by et.date from A;
 B: update spread_tob_pct:n mavg spread_tob_pct, spread_X_pct: n mavg spread_X_pct, spread_2X_pct: n mavg spread_2X_pct, spread_3X_pct: n mavg spread_3X_pct from B;
 B
 DOTkucoinspread: B

 // DOTUSDT CRYPTOCOM

 A: DOTUSDT_CC
 MAP:(`DOTUSDT`DOTUSDT)!(x;x);
 A: update wbpx_X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 MAP:(`DOTUSDT`DOTUSDT)!(y;y);
 A: update wbpx_2X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_2X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 MAP:(`DOTUSDT`DOTUSDT)!(z;z);
 A: update wbpx_3X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_3X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 // calculate bid-ask spreads for tob, amount Y, 2Y, 5Y
 A: update spread_tob: (bask - bbid), spread_X: (wapx_X - wbpx_X), spread_2X: (wapx_2X - wbpx_2X), spread_3X: (wapx_3X - wbpx_3X) from A;
 // calculate bid-ask spreads in percent terms for tob, amount Y, 2Y, 5Y
 A: update spread_tob_pct: spread_tob % bbid, spread_X_pct: spread_X % bbid, spread_2X_pct: spread_2X % bbid, spread_3X_pct: spread_3X % bbid from A;
 // median percentage spreads by date, sym, ex
 B: select med spread_tob_pct, med spread_X_pct, med spread_2X_pct, med spread_3X_pct by et.date from A;
 B: update spread_tob_pct:n mavg spread_tob_pct, spread_X_pct: n mavg spread_X_pct, spread_2X_pct: n mavg spread_2X_pct, spread_3X_pct: n mavg spread_3X_pct from B;
 B
 DOTUSDTCCspread: B

  // DOTUSD CRYPTOCOM

 A: DOTUSD_CC
 MAP:(`DOTUSD`DOTUSD)!(x;x);
 A: update wbpx_X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 MAP:(`DOTUSD`DOTUSD)!(y;y);
 A: update wbpx_2X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_2X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 MAP:(`DOTUSD`DOTUSD)!(z;z);
 A: update wbpx_3X: {[s;bc;bp] :wpx[s;`buy;bc;bp]}'[sym;sums each bv;bp], wapx_3X: {[s;ac;ap] :wpx[s;`sell;ac;ap]}'[sym;sums each av;ap] from A;
 // calculate bid-ask spreads for tob, amount Y, 2Y, 5Y
 A: update spread_tob: (bask - bbid), spread_X: (wapx_X - wbpx_X), spread_2X: (wapx_2X - wbpx_2X), spread_3X: (wapx_3X - wbpx_3X) from A;
 // calculate bid-ask spreads in percent terms for tob, amount Y, 2Y, 5Y
 A: update spread_tob_pct: spread_tob % bbid, spread_X_pct: spread_X % bbid, spread_2X_pct: spread_2X % bbid, spread_3X_pct: spread_3X % bbid from A;
 // median percentage spreads by date, sym, ex
 B: select med spread_tob_pct, med spread_X_pct, med spread_2X_pct, med spread_3X_pct by et.date from A;
 B: update spread_tob_pct:n mavg spread_tob_pct, spread_X_pct: n mavg spread_X_pct, spread_2X_pct: n mavg spread_2X_pct, spread_3X_pct: n mavg spread_3X_pct from B;
 B
 DOTUSDCCspread: B
