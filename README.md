# Polkadot (DOT) liquidity across exchanges

This repository contains kdb+/q research code, charts, and a supporting report examining liquidity across cryptocurrency exchanges. Using Polkadot’s native token, DOT, as a case study, it measures market liquidity through order book depth, slippage, and spread, comparing these measures across venues and trade sizes using tick-by-tick order book data gathered directly from exchanges over six months.

## Repository contents

| File | Purpose |
| --- | --- |
| [dot_liquidity.q](dot_liquidity.q) | Original research workflow with scratchpad experiments removed: sampling, depth, slippage, spreads, exchange comparisons, and trade/sweep analysis |
| [charts/](charts/) | Twelve later-study screenshots, five spread charts extracted from report figures 12–16, and the workflow diagram |
| [September report](Parity%20DOT%20Liquidity%20Analysis%20copy.docx) | Supporting explanation and figures for depth, slippage, and spreads |

## Data flow

[![DOT analysis workflow from historical quote data through sampling, depth, slippage and spread calculations to exchange comparisons](charts/analysis-data-flow.png)](charts/analysis-data-flow.png)

[Editable diagram source](charts/analysis-data-flow.mmd)

[Findings](#what-the-comparisons-revealed) · [Research context and scale](#research-context-and-scale) · [Data and calculations](#data-and-calculations) · [Code and reproduction notes](#code-and-reproduction-notes)

## What the comparisons revealed

### Depth differed substantially across venues

Gate.io’s depth rose strongly into September before declining sharply in October. Crypto.com’s DOT/USD depth increased markedly around August. KuCoin remained much shallower than Gate.io in the displayed depth bands.

<a href="charts/depth-05pct-log.jpg"><img src="charts/depth-05pct-log.jpg" alt="DOT depth within 0.5% of midpoint across five markets, with a logarithmic vertical axis" width="600"></a>

The logarithmic scale makes smaller venues readable alongside Gate.io. The linear view below shows the magnitude of Gate.io’s rise and subsequent fall within the 1% band.

<a href="charts/depth-1pct-linear.jpg"><img src="charts/depth-1pct-linear.jpg" alt="DOT depth within 1% of midpoint across five markets, with a linear vertical axis" width="600"></a>

### Execution conditions evolved differently by venue

At the 50k target, Crypto.com’s DOT/USD slippage fell substantially across the period. KuCoin’s slippage rose later in the study, while Gate.io remained comparatively low. This comparison connects changes in the displayed book to the estimated cost of executing a larger trade.

<a href="charts/slippage-50k.jpg"><img src="charts/slippage-50k.jpg" alt="Average bid and ask slippage for a 50k quote-currency target across five DOT markets" width="600"></a>

[5k comparison](charts/slippage-5k.jpg) · [10k comparison](charts/slippage-10k.jpg) · [25k comparison](charts/slippage-25k.jpg) · [100k comparison](charts/slippage-100k.jpg)

### Spreads at different trade sizes

Figures 12–16 in the September report compare spreads at the best bid and ask (top of book), and weighted spreads for 5,000, 10,000 and 15,000 DOT. The spread calculations use one-minute samples, daily medians and a 30-day MA.

<a href="charts/spread-gateio-dotusdt.jpg"><img src="charts/spread-gateio-dotusdt.jpg" alt="Figure 12: Gate.io DOT/USDT median spreads at top of book and 5k, 10k and 15k DOT" width="600"></a>

In the Gate.io example, weighted spreads for larger quantities narrowed over the period, while the top-of-book spread finished slightly higher. The original vertical axis shows spread divided by best bid: 0.001 corresponds to 0.1%, or 10 basis points.

[Figure 13: OKX DOT/USDT](charts/spread-okx-dotusdt.jpg) · [Figure 14: Crypto.com DOT/USDT](charts/spread-cryptocom-dotusdt.jpg) · [Figure 15: Crypto.com DOT/USD](charts/spread-cryptocom-dotusd.jpg) · [Figure 16: KuCoin DOT/USDT](charts/spread-kucoin-dotusdt.jpg)

The charts describe displayed liquidity and simulated execution at observation times. They provide evidence of venue differences and changes over time, without establishing their causes.

## Research context and scale

This project showcases the kdb+/q analysis used to evaluate trading liquidity for Polkadot’s native token, DOT. It examines how much could be bought or sold close to the market price, how the estimated cost of executing a trade changed with its size, and how those conditions evolved across exchanges over almost six months. Polkadot connects specialized blockchains through shared security, and DOT has ranked among the largest cryptocurrencies by market capitalization for years. [Polkadot overview](https://www.coingecko.com/en/coins/polkadot), [2020 market ranking](https://coinmarketcap.com/historical/20200905/), [2024 market ranking](https://coinmarketcap.com/historical/20240901/)

The study covers DOT/USDT on OKX, KuCoin, Gate.io, and Crypto.com, plus DOT/USD on Crypto.com, from May to early November 2024.

### What each order book record contains

An exchange’s order book lists the prices at which participants are willing to buy and sell, together with the quantity available at each price. As orders are added, changed, or cancelled, the book changes. The firm collected these changes directly from exchange feeds, tick by tick, and stored successive views of the recorded book in its kdb+ historical database. Each quote record contains four lists covering the recorded levels—buy prices, buy quantities, sell prices, and sell quantities—alongside its timestamp and market identifiers. Analyzing one record therefore involves working through multiple price levels and their associated quantities.

### The scale of the historical data

**Each trading pair on each exchange generates millions of quote updates per day. This study draws on almost six months of that history across five markets.** For a sense of scale, an illustrative rate of five million records per market per day across 180 days and five markets amounts to 4.5 billion records, each carrying those four lists. This example uses an assumed collection rate to illustrate the scale.

### Working through the recorded prices and quantities

The calculations also operate across the price and quantity lists inside each sampled record. To measure market depth, the code finds the buy and sell prices within a chosen distance of the current market price and adds the quantities available there. To estimate execution costs, it works through successive price levels until a target trade size is filled, accounts for a partially used final level, and calculates the average execution price weighted by the quantity traded. Repeating those calculations at different trade sizes and comparing their evolution across venues requires both careful handling of the data and an understanding of market mechanics.

I used q to query and sample the historical records, perform these calculations on the sampled books, and aggregate the results into comparable time series. The script reads the history in date chunks and releases intermediate tables to manage memory. It combines processing of a large historical dataset with calculations over the price and volume lists inside each selected record, producing depth and slippage comparisons that can support an assessment of liquidity provision.

## Data and calculations

### Data and study window

The depth and slippage analysis shown in the diagram uses the historical kdb+ `quote` table, populated with tick-by-tick order book updates collected directly from exchanges. Each record identifies an exchange and trading pair and contains a timestamp, best bid and ask prices, best-level volumes, and arrays of prices and volumes deeper in the order book.

| Data | Fields | Role in the analysis |
| --- | --- | --- |
| Time and market | `date`, `et`, `sym`, `ex` | Filter the period, sample observations, and compare venues |
| Best prices | `bbid`, `bask` | Calculate midpoint and slippage reference prices |
| Best-level volumes | `bbvol`, `bavol` | Measure top-of-book depth |
| Recorded book levels | `bp`, `bv`, `ap`, `av` | Sum depth within price bands and simulate execution across levels |

The saved script starts on May 10, 2024 and uses a moving end date of two days before execution. The selected charts cover May to early November and were captured on November 10–11, 2024. The sampling calls retain the first observed book in each ten-minute bucket. Data is read in four date chunks, releasing intermediate tables to manage memory.

### Calculations

| Measure | Calculation | Aggregation and comparison |
| --- | --- | --- |
| Top-of-book depth | Average the best bid and best ask volumes | Daily median followed by a 15-day MA |
| 0.5% and 1% depth | Calculate midpoint as `(best bid + best ask) / 2`, then sum bid and ask volumes within each band | Daily average combined depth followed by a 15-day MA |
| Slippage | Convert the target quote amount into DOT at the best price, consume successive price levels, adjust the last level, and calculate the weighted price deviation | Average bid and ask deviations, smooth the series, then compare exchanges at selected trade sizes |
| Best-price and weighted spreads | Calculate best ask minus best bid and weighted ask minus weighted bid at 5,000, 10,000 and 15,000 DOT; divide by best bid | Shared sampled quote tables, daily medians and a 30-day MA |

Depth is measured in DOT. Slippage is expressed as a percentage of the best price on the relevant side. A target exceeding the recorded book volume returns a missing value. The saved comparison queries cover 5k, 10k, 25k, 50k, 75k, and 100k quote-currency targets. USD and USDT pairs retain their original denominations.

## Code and reproduction notes

The supporting report supplies background and spread comparisons in figures 12–16. The featured depth and slippage figures use the May–November chart set and its 0.5%/1% depth bands. The schematic follows the supporting report’s depth bands: top of book, 100 bps (1%) and 200 bps (2%); these differ from the later charts and saved script. The combined script reuses the same ten-minute quote tables for depth, slippage and spreads. The report’s spread figures were generated with one-minute samples; reproducing their sampling requires setting the quote-table sampling argument to 1.

The included script retains the original header, function names, calculations, parameters, and interactive workflow. Scratch experiments, copied ALGO examples, simulated firm-depth data, and diagnostic queries have been removed. The same cleaned research script is also available at [source/DOT Analysis.q](source/DOT%20Analysis.q).

The charted depth and slippage workflow uses `quote` data, with the original script also fetching prepared Crypto.com quote tables from port 7002. The 5k/10k/25k comparison queries use earlier `DOT*_slippage` tables from that analysis session. The original script also contains additional trade-count, sweep-size, and trade-volume research sections, retained during cleanup, which use `DOTsweeps` and `trade`. These are separate from the quote-based workflow illustrated above.

The spread section in `dot_liquidity.q` retains the weighted-price helper and five market-specific calculations from `DOT depth & slip Analysis.q`. It reuses `DOTUSDT_OKX`, `DOTUSDT_GATE`, `DOTUSDT_KUCOIN`, `DOTUSDT_CC` and `DOTUSD_CC`, and groups by their `et` timestamp. Spread formulas and output table names are preserved. The separate sampling workflow is omitted to avoid reloading the same markets. Original sources and pre-merge files are preserved in the local research archive. Source comparison is complete; execution verification remains pending.

The saved research file contains multiple analysis stages. The report specifies one-minute samples and a 30-day MA for its slippage figures 7–11; the schematic uses that reported MA. The saved script instead passes 10 to the slippage function and multiplies it by 1,440 on a ten-minute grid, equivalent to a 100-day window. These saved settings do not match the report. The screenshot labelled 75k also appears to repeat the 10k series and requires confirmation. These details need reconciliation before claiming exact reproduction of every chart. The original historical database is required to rerun the analysis.
