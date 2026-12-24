# Large-scale order book analysis with kdb+ and q

I used **kdb+ and q** to analyze nearly six months of tick-by-tick order book data collected directly from four exchanges. Across five markets for DOT, the native token of the Polkadot blockchain, I measured how liquidity changed over time using depth, slippage and spreads.

**Each market generated millions of quote updates per day.** At an illustrative rate of five million updates per market per day, five markets would generate **4.5 billion records in 180 days**. Each record contains four lists of prices and quantities, so even a single observation can involve calculations across many price levels.

[Research code](dot_liquidity.q) · [Charts](charts/) · [September report (Word)](Parity%20DOT%20Liquidity%20Analysis%20copy.docx) · [Methods](#methods-and-data)

## How the analysis works

A trading team needs to know how much it can buy or sell close to the current price and how quickly costs rise as orders get larger. I used q to turn individual exchange updates into comparable measures of liquidity over time. The diagram shows the September report’s methodology.

[![Exchange feeds flow into the kdb+ quote table, where q filters order books and calculates depth, slippage and spreads](charts/analysis-data-flow.png)](charts/analysis-data-flow.png)

## From tick data to comparable markets

An exchange’s **order book** lists what buyers are willing to pay and what sellers are asking, along with the quantity available at each price. Every time someone places, changes or cancels an order, the available liquidity can change. The exchange feeds captured those changes tick by tick.

The challenge was to compare markets that update at different rates. A busy minute can generate far more records than a quiet one. Averaging every update would give that busy minute more influence over the daily result.

I handled this in three steps in **kdb+ and q**.

1. **Query the history in batches.** I filtered the historical `quote` table by trading pair and exchange, split the date range into four parts and released intermediate tables to manage memory.
2. **Sample on a common clock.** I selected the first recorded book in each time interval. On the saved script’s ten-minute grid, that gives up to 144 snapshots per market per day, or **129,600 snapshots** across five markets over an illustrative 180 days.
3. **Calculate and compare.** For each snapshot, I worked through the buy and sell orders at successive prices. I repeated the calculations for different trade sizes, then aligned the results by date to compare exchanges.

Sampling makes longer-term trends easier to compare. It can also miss a brief drop in liquidity between snapshots.

## What changed across exchanges

### Gate.io’s depth fell sharply in October

Depth measures how much DOT was available near the market price. Gate.io’s depth rose into September and fell sharply in October. Crypto.com’s DOT/USD depth increased in August, while KuCoin remained much shallower than Gate.io.

<a href="charts/depth-05pct-log.jpg"><img src="charts/depth-05pct-log.jpg" alt="DOT depth within 0.5% of midpoint across five markets, with a logarithmic vertical axis" width="600"></a>

The first chart uses a logarithmic scale so smaller markets remain visible alongside Gate.io. It counts DOT available within 0.5% of the midpoint between the best buy and sell prices. The next chart widens the band to 1% and uses a linear scale to show the absolute difference in available DOT.

<a href="charts/depth-1pct-linear.jpg"><img src="charts/depth-1pct-linear.jpg" alt="DOT depth within 1% of midpoint across five markets, with a linear vertical axis" width="600"></a>

### Slippage fell for large DOT/USD orders on Crypto.com

Slippage measures how far the average price of a trade moves from the best available price as the order uses up available liquidity. For orders of 50,000 USD or USDT, slippage fell on Crypto.com’s DOT/USD market, stayed relatively low on Gate.io and rose on KuCoin late in the study.

<a href="charts/slippage-50k.jpg"><img src="charts/slippage-50k.jpg" alt="Average bid and ask slippage for a 50k quote-currency target across five DOT markets" width="600"></a>

Compare other order sizes in USD or USDT · [5k](charts/slippage-5k.jpg) · [10k](charts/slippage-10k.jpg) · [25k](charts/slippage-25k.jpg) · [100k](charts/slippage-100k.jpg)

### Trade size changed the picture on Gate.io

On Gate.io, the spread at the best prices widened slightly even as spreads for larger quantities narrowed. Looking only at the best prices would have missed that improvement.

The blue line tracks the gap between the best buy and sell prices, known as the top-of-book spread. For 15,000 DOT, the red line shows the weighted spread falling from roughly **0.18% to 0.09%**. The other two order sizes followed a similar pattern.

<a href="charts/spread-gateio-dotusdt.jpg"><img src="charts/spread-gateio-dotusdt.jpg" alt="Figure 12: Gate.io DOT/USDT median spreads at top of book and 5k, 10k and 15k DOT" width="600"></a>

Other markets · [OKX](charts/spread-okx-dotusdt.jpg) · [Crypto.com DOT/USDT](charts/spread-cryptocom-dotusdt.jpg) · [Crypto.com DOT/USD](charts/spread-cryptocom-dotusd.jpg) · [KuCoin](charts/spread-kucoin-dotusdt.jpg)

## Methods and data

I compared DOT/USDT on OKX, KuCoin, Gate.io and Crypto.com, plus DOT/USD on Crypto.com. The depth and slippage charts span May to early November 2024. The spread charts come from the September report covering May through August.

### What one quote contains

| Fields in the kdb+ table | What they tell us |
| --- | --- |
| `date`, `et`, `sym`, `ex` | When the update occurred, which pair was quoted and on which exchange |
| `bbid`, `bask`, `bbvol`, `bavol` | The highest buying price, lowest selling price and quantity available at each |
| `bp`, `bv`, `ap`, `av` | Four lists pairing each buy and sell price with the quantity available there |

### How one snapshot becomes a slippage measurement

Suppose sellers offer 3,000 DOT at $5.00 and another 4,000 DOT at $5.02. A simulated purchase of 5,000 DOT takes all 3,000 at the first price and only 2,000 at the second. The average price paid is **$5.008 per DOT**, or **0.16% above the best ask**.

That partial fill matters. Using all 4,000 DOT at the second price would overstate the cost of this order. The q function repeats this calculation on both sides of the book and across trade sizes.

### Calculations and smoothing

| Measure | Calculation |
| --- | --- |
| Depth | Average the quantities at the best bid and ask. For each price band, sum the DOT available on both sides around the midpoint. Apply a 15-day moving average (MA) to daily median top-of-book depth and daily mean band depth. |
| Slippage | Simulate filling an order across price levels, using only the required quantity at the final level. Compare the volume-weighted price with the best price on each side, then average the two percentage deviations. Return a missing value if the book cannot fill the order. |
| Spread | Subtract bid from ask at the best prices and at weighted prices for 5k, 10k and 15k DOT. Divide by the best bid, take daily medians and apply a 30-day MA. On the chart, 0.001 equals 0.1%. |

The simulations use displayed liquidity. Actual execution prices can change before an order reaches the exchange.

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
