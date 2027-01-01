# Forest cover type: short summary

**Problem:** Can map measurements predict which of seven cover types grows on a piece of land?

**What I found in the data**

- Elevation separates the types best, from Cottonwood/Willow (median 2,231 m) to Krummholz (3,364 m).
- All Cottonwood/Willow is in Wilderness Area 4, usually about 30 m from water.
- Douglas-fir mostly faces north.

**Model:** random forest, checked on 3,024 rows it did not train on.

| Model | Accuracy | Macro F1 |
|---|---:|---:|
| **Random forest** | **86.9%** | **0.866** |
| KNN, not scaled | 85.1% | 0.847 |
| KNN, scaled | 80.9% | 0.805 |
| Decision tree | 78.3% | 0.781 |
| Baseline | 14.3% | 0.036 |

**Kaggle public score:** 0.74470. It is lower than my local score, likely because the test data has more of the two hardest types.

**Most important predictors:** elevation by far, then distance to roads, wilderness area, distance to water and soil type.

**Most confused types:** Spruce/Fir with Lodgepole Pine (about a third of the errors), then Douglas-fir with Ponderosa Pine.

**Main limitations**

- The training data has equal numbers of each type, but real forests don't.
- The validation rows were picked at random, so the local score may be too high for a new area.
- The data only covers four wilderness areas in Colorado.
