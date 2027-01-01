# NYC taxi trip duration: management summary

**Problem:** Estimate how long a taxi ride will take before it starts, using only the pickup time, the pickup and drop-off points, the passenger count and the vendor.

**What affects trip time**

- The typical trip is 11 minutes.
- Distance matters the most, then the hour.
- On weekdays, the same 2 to 3 km ride takes about 7 minutes at 5 am and 15 minutes at 11 am.
- Trips across Midtown and from Manhattan to Brooklyn take about 30% longer than other trips of the same distance.

**Model:** boosted trees, trained on earlier trips and tested on the latest 20%.

| Model | RMSLE (lower is better) | Typical error |
|---|---:|---:|
| **Boosted trees** | **0.401** | **1.9 min** |
| Linear regression | 0.474 | 2.5 min |
| Median by distance | 0.560 | 3.2 min |
| Overall median | 0.813 | 5.3 min |

**Kaggle public score:** 0.38819 RMSLE

**How to use it:** show passengers a range, like "11 to 20 minutes", help drivers plan their next trip, and tell dispatchers when cars will be free. It should not be used to punish drivers.

**Least reliable for:** airport trips, trips over 30 minutes (guessed about 7 minutes too short), weekday afternoons and very short rides.

**Main limitations:** no traffic, weather or event data, only January to June 2016, and about 2,000 trips where the meter was likely left on.
