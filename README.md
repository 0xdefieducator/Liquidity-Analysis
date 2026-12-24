# Polkadot (DOT) liquidity across exchanges

Where could a trader buy or sell a large amount of DOT, the native token of the Polkadot blockchain, with the least price impact? I used **kdb+ and q** to compare order book depth, slippage and spreads across five markets using nearly six months of tick-by-tick data collected directly from four exchanges.

**One finding** — On Gate.io, the spread for 15,000 DOT nearly halved while the gap between the best buy and sell prices widened slightly. A trader looking only at the best prices would have missed the improvement for larger orders.

[Research code](dot_liquidity.q) · [Charts](charts/) · [September report (Word)](Parity%20DOT%20Liquidity%20Analysis%20copy.docx) · [Methods](#methods-and-data)

## How the analysis works

I drew samples from millions of daily quote updates per market, simulated trades at different sizes and compared the results over time. The diagram shows the September report’s methodology.

[![Exchange feeds flow into the kdb+ quote table, where q filters order books and calculates depth, slippage and spreads](charts/analysis-data-flow.png)](charts/analysis-data-flow.png)

## What changed across exchanges

### Gate.io’s depth fell sharply in October

Depth measures how much DOT was available near the market price. Gate.io’s depth rose into September and fell sharply in October. Crypto.com’s DOT/USD depth increased in August, while KuCoin remained much shallower than Gate.io.

<a href="charts/depth-05pct-log.jpg"><img src="charts/depth-05pct-log.jpg" alt="DOT depth within 0.5% of midpoint across five markets, with a logarithmic vertical axis" width="600"></a>

The logarithmic scale makes smaller markets easier to compare. The linear chart highlights the size of Gate.io’s swing.

<a href="charts/depth-1pct-linear.jpg"><img src="charts/depth-1pct-linear.jpg" alt="DOT depth within 1% of midpoint across five markets, with a linear vertical axis" width="600"></a>

### Slippage fell for large DOT/USD orders on Crypto.com

Slippage measures how far the average price of a trade moves from the best available price as the order uses up available liquidity. For orders of 50,000 USD or USDT, slippage fell on Crypto.com’s DOT/USD market, stayed relatively low on Gate.io and rose on KuCoin late in the study.

<a href="charts/slippage-50k.jpg"><img src="charts/slippage-50k.jpg" alt="Average bid and ask slippage for a 50k quote-currency target across five DOT markets" width="600"></a>

Compare other order sizes in USD or USDT · [5k](charts/slippage-5k.jpg) · [10k](charts/slippage-10k.jpg) · [25k](charts/slippage-25k.jpg) · [100k](charts/slippage-100k.jpg)

### Trade size changed the picture on Gate.io

The blue line tracks the gap between the best buy and sell prices, known as the top-of-book spread. For 15,000 DOT, the red line shows the weighted spread falling from roughly **0.18% to 0.09%**. The other two order sizes followed a similar pattern.

<a href="charts/spread-gateio-dotusdt.jpg"><img src="charts/spread-gateio-dotusdt.jpg" alt="Figure 12: Gate.io DOT/USDT median spreads at top of book and 5k, 10k and 15k DOT" width="600"></a>

Other markets · [OKX](charts/spread-okx-dotusdt.jpg) · [Crypto.com DOT/USDT](charts/spread-cryptocom-dotusdt.jpg) · [Crypto.com DOT/USD](charts/spread-cryptocom-dotusd.jpg) · [KuCoin](charts/spread-kucoin-dotusdt.jpg)

## Methods and data

I compared DOT/USDT on OKX, KuCoin, Gate.io and Crypto.com, plus DOT/USD on Crypto.com. The depth and slippage charts span May to early November 2024. The spread charts come from the September report covering May through August.

Each order book update contains four lists of prices and quantities, one pair for buyers and one for sellers. At an illustrative five million updates per market per day, five markets over 180 days would produce **4.5 billion records**. To manage memory, I queried the kdb+ `quote` table in four date ranges and released intermediate tables between steps.

<details>
<summary><strong>Calculations and smoothing</strong></summary>

| Measure | Calculation |
| --- | --- |
| Depth | Average the quantities at the best bid and ask. For each price band, sum the DOT available on both sides around the midpoint. Apply a 15-day moving average (MA) to daily median top-of-book depth and daily mean band depth. |
| Slippage | Simulate filling an order across price levels, using only the required quantity at the final level. Compare the volume-weighted price with the best price on each side, then average the two percentage deviations. Return a missing value if the book cannot fill the order. |
| Spread | Subtract bid from ask at the best prices and at weighted prices for 5k, 10k and 15k DOT. Divide by the best bid, take daily medians and apply a 30-day MA. On the chart, 0.001 equals 0.1%. |

The simulations use displayed liquidity. Actual execution prices can change before an order reaches the exchange.

</details>

<details>
<summary><strong>Report settings and requirements for rerunning the code</strong></summary>

| Setting | September report and diagram | Saved q script |
| --- | --- | --- |
| Order book samples | Every minute | First update in each ten-minute interval |
| Depth bands around midpoint | 1% and 2% | 0.5% and 1% |
| Slippage targets | Fixed amounts of DOT | USD or USDT converted to DOT |
| Slippage smoothing | 30-day MA | 14,400 ten-minute intervals, equivalent to 100 days |

The script starts on May 10, 2024 and ends two days before execution. It requires the original historical database and retrieves prepared Crypto.com tables from port 7002. The 5k, 10k and 25k comparisons rely on prior `DOT*_slippage` tables. Additional trade and sweep queries require `trade` and `DOTsweeps`.

The original data is unavailable here, so exact chart reproduction remains unverified. The 75k screenshot appears to duplicate the 10k series and is excluded from the comparisons above.

[Editable diagram](charts/analysis-data-flow.mmd) · [Alternate copy of the q script](source/DOT%20Analysis.q)

</details>
