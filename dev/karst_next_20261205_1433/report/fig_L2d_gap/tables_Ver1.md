@@ first
| Landscape set | Gap, nat per cell | Reach, % of the gap | Word | Repair minus default KARST | Repair minus neutral | KARST's values minus equal fitness, same map |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 1.291 [1.126, 1.447] | 52.1 [41.6, 63.4] | **both, not separated** | +0.268 [+0.166, +0.361] better | +0.001 [−0.152, +0.110] not shown to differ | +0.151 [+0.057, +0.230] better |
| Coupling: strongest | 0.687 [0.548, 0.856] | 80.2 [74.7, 84.8] | **mainly reach** | +0.278 [+0.220, +0.299] better | −0.134 [−0.189, −0.093] below | −0.008 [−0.022, +0.002] no difference |
| Coupling set at −0.50 | 0.960 [0.808, 1.131] | 73.5 [70.2, 77.1] | **mainly reach** | +0.305 [+0.260, +0.384] better | −0.234 [−0.262, −0.160] below | −0.009 [−0.044, +0.013] no difference |
| Coupling set at −0.25 | 1.054 [0.925, 1.190] | 71.0 [66.5, 75.5] | **mainly reach** | +0.322 [+0.286, +0.383] better | −0.248 [−0.296, −0.209] below | −0.005 [−0.034, +0.016] no difference |
| Coupling set at 0 | 1.318 [1.153, 1.488] | 65.6 [59.1, 71.0] | **mainly reach** | +0.381 [+0.278, +0.486] better | −0.291 [−0.329, −0.222] below | −0.023 [−0.048, −0.000] no difference |
| Coupling set at +0.25 | 1.495 [1.358, 1.638] | 60.1 [53.4, 66.3] | **mainly reach** | +0.432 [+0.298, +0.484] better | −0.280 [−0.333, −0.224] below | −0.063 [−0.112, +0.051] no difference |

@@ split_size
| Landscape set | Units | Bases | Starting cells lost | Cells lost on the way | Wrong fitness values | Gap [95%] | Medians: the three parts; gap [95%] |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 3,888 | 23 | +0.466 | +0.207 | +0.618 | 1.291 [1.126, 1.447] | +0.415; +0.212; +0.469; 1.342 [1.118, 1.462] |
| Coupling: strongest | 846 | 25 | +0.374 | +0.177 | +0.136 | 0.687 [0.548, 0.856] | +0.354; +0.148; +0.107; 0.590 [0.466, 0.730] |
| Coupling set at −0.50 | 1,119 | 25 | +0.444 | +0.261 | +0.255 | 0.960 [0.808, 1.131] | +0.404; +0.239; +0.194; 0.900 [0.669, 1.024] |
| Coupling set at −0.25 | 1,256 | 25 | +0.469 | +0.280 | +0.305 | 1.054 [0.925, 1.190] | +0.410; +0.269; +0.287; 1.091 [0.863, 1.149] |
| Coupling set at 0 | 1,362 | 25 | +0.486 | +0.379 | +0.454 | 1.318 [1.153, 1.488] | +0.498; +0.345; +0.377; 1.201 [1.076, 1.518] |
| Coupling set at +0.25 | 1,419 | 25 | +0.505 | +0.392 | +0.597 | 1.495 [1.358, 1.638] | +0.545; +0.368; +0.522; 1.476 [1.238, 1.629] |

@@ split_main
| Landscape set | Reading | Bases | Gap, nat per cell | Starting cells lost, % | Cells lost on the way, % | Wrong fitness values, % | Reach, % | Word |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | all days | 23 | 1.291 [1.126, 1.447] | 36.1 [26.8, 46.5] | 16.0 [12.5, 19.7] | 47.9 [36.6, 58.4] | 52.1 [41.6, 63.4] | both, not separated |
| Coupling: strongest | all days | 25 | 0.687 [0.548, 0.856] | 54.4 [49.0, 59.6] | 25.8 [22.7, 29.7] | 19.8 [15.2, 25.3] | 80.2 [74.7, 84.8] | mainly reach |
| Coupling set at −0.50 | all days | 25 | 0.960 [0.808, 1.131] | 46.3 [39.7, 52.6] | 27.2 [22.4, 32.4] | 26.5 [22.9, 29.8] | 73.5 [70.2, 77.1] | mainly reach |
| Coupling set at −0.25 | all days | 25 | 1.054 [0.925, 1.190] | 44.4 [39.1, 50.2] | 26.6 [23.5, 30.2] | 29.0 [24.5, 33.5] | 71.0 [66.5, 75.5] | mainly reach |
| Coupling set at 0 | all days | 25 | 1.318 [1.153, 1.488] | 36.8 [31.5, 42.3] | 28.8 [23.5, 34.0] | 34.4 [29.0, 40.9] | 65.6 [59.1, 71.0] | mainly reach |
| Coupling set at +0.25 | all days | 25 | 1.495 [1.358, 1.638] | 33.8 [27.5, 39.7] | 26.3 [22.4, 30.5] | 39.9 [33.7, 46.6] | 60.1 [53.4, 66.3] | mainly reach |

@@ split_day
| Landscape set | Reading | Bases | Gap, nat per cell | Starting cells lost, % | Cells lost on the way, % | Wrong fitness values, % | Reach, % | Word |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | day 11 | 23 | 0.670 [0.558, 0.787] | 50.8 [44.2, 58.0] | 17.4 [12.4, 21.7] | 31.8 [26.2, 38.8] | 68.2 [61.2, 73.8] | mainly reach |
| Own landscapes | day 26 | 23 | 1.233 [1.034, 1.451] | 44.0 [34.3, 54.3] | 15.9 [11.4, 20.2] | 40.1 [30.1, 50.8] | 59.9 [49.2, 69.9] | both, not separated |
| Own landscapes | day 70 | 23 | 1.969 [1.607, 2.354] | 26.1 [16.8, 37.8] | 15.7 [11.4, 20.7] | 58.2 [45.3, 68.8] | 41.8 [31.2, 54.7] | both, not separated |
| Coupling: strongest | day 11 | 25 | 1.279 [1.147, 1.419] | 60.2 [57.0, 63.1] | 23.7 [20.8, 27.0] | 16.0 [13.7, 18.6] | 84.0 [81.4, 86.3] | mainly reach |
| Coupling: strongest | day 26 | 25 | 0.632 [0.392, 0.902] | 49.7 [40.9, 56.0] | 28.7 [23.3, 36.3] | 21.6 [17.7, 25.5] | 78.4 [74.5, 82.3] | mainly reach |
| Coupling: strongest | day 70 | 25 | 0.117 [0.004, 0.318] | 14.0 [1.5, 38.3] | 31.9 [27.5, 83.4] | 54.0 [13.0, 60.7] | 46.0 [39.3, 87.0] | both, not separated |
| Coupling set at −0.50 | day 11 | 25 | 1.464 [1.344, 1.589] | 53.8 [48.3, 58.9] | 24.7 [20.6, 29.1] | 21.5 [18.9, 24.2] | 78.5 [75.8, 81.1] | mainly reach |
| Coupling set at −0.50 | day 26 | 25 | 1.113 [0.858, 1.399] | 40.6 [30.7, 49.4] | 30.1 [23.3, 37.1] | 29.3 [24.7, 33.8] | 70.7 [66.2, 75.3] | mainly reach |
| Coupling set at −0.50 | day 70 | 25 | 0.285 [0.096, 0.534] | 29.2 [11.7, 43.1] | 29.0 [17.5, 39.5] | 41.8 [36.2, 51.8] | 58.2 [48.2, 63.8] | both, not separated |
| Coupling set at −0.25 | day 11 | 25 | 1.438 [1.306, 1.568] | 52.5 [47.7, 57.2] | 24.0 [21.2, 27.1] | 23.6 [20.6, 26.6] | 76.4 [73.4, 79.4] | mainly reach |
| Coupling set at −0.25 | day 26 | 25 | 1.276 [1.083, 1.469] | 41.5 [36.2, 47.1] | 28.7 [25.3, 32.6] | 29.8 [25.9, 33.7] | 70.2 [66.3, 74.1] | mainly reach |
| Coupling set at −0.25 | day 70 | 25 | 0.441 [0.174, 0.764] | 26.7 [16.4, 36.9] | 29.1 [18.9, 46.8] | 44.2 [30.7, 54.2] | 55.8 [45.8, 69.3] | both, not separated |
| Coupling set at 0 | day 11 | 25 | 1.468 [1.352, 1.590] | 49.0 [43.6, 54.2] | 25.7 [21.9, 29.6] | 25.3 [22.1, 28.7] | 74.7 [71.3, 77.9] | mainly reach |
| Coupling set at 0 | day 26 | 25 | 1.647 [1.444, 1.863] | 36.7 [30.8, 43.1] | 30.6 [24.7, 36.6] | 32.6 [27.9, 38.5] | 67.4 [61.5, 72.1] | mainly reach |
| Coupling set at 0 | day 70 | 25 | 0.839 [0.522, 1.190] | 15.7 [9.5, 22.3] | 30.3 [21.3, 40.3] | 53.9 [43.4, 65.9] | 46.1 [34.1, 56.6] | both, not separated |
| Coupling set at +0.25 | day 11 | 25 | 1.352 [1.184, 1.514] | 49.8 [45.0, 53.9] | 21.9 [19.7, 24.0] | 28.3 [25.0, 32.3] | 71.7 [67.7, 75.0] | mainly reach |
| Coupling set at +0.25 | day 26 | 25 | 1.760 [1.583, 1.942] | 38.7 [32.5, 44.3] | 25.1 [21.8, 28.7] | 36.1 [31.2, 41.7] | 63.9 [58.3, 68.8] | mainly reach |
| Coupling set at +0.25 | day 70 | 25 | 1.372 [1.077, 1.687] | 11.7 [7.0, 18.1] | 32.0 [22.4, 43.2] | 56.3 [45.0, 65.7] | 43.7 [34.3, 55.0] | both, not separated |

@@ split_own
| Landscape set | Reading | Bases | Gap, nat per cell | Starting cells lost, % | Cells lost on the way, % | Wrong fitness values, % | Reach, % | Word |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | rate 1.1e-4 | 8 | 1.435 [1.197, 1.659] | 16.2 [9.9, 22.6] | 13.9 [9.9, 18.5] | 69.9 [61.4, 78.8] | 30.1 [21.2, 38.6] | mainly values |
| Own landscapes | rate 4.9e-4 | 7 | 1.361 [1.200, 1.521] | 35.0 [26.4, 42.9] | 20.9 [15.9, 27.1] | 44.1 [33.0, 55.8] | 55.9 [44.2, 67.0] | both, not separated |
| Own landscapes | rate 2.2e-3 | 8 | 1.085 [0.761, 1.410] | 63.6 [50.6, 74.2] | 13.5 [4.8, 20.7] | 23.0 [12.5, 36.9] | 77.0 [63.1, 87.5] | mainly reach |
| Own landscapes | event on scattered single karyotypes | 23 | 1.288 [0.992, 1.602] | 43.5 [28.5, 57.3] | 11.5 [7.1, 16.7] | 45.0 [29.8, 61.4] | 55.0 [38.6, 70.2] | both, not separated |
| Own landscapes | event on a chromosome | 21 | 1.159 [0.884, 1.424] | 25.3 [17.4, 34.1] | 21.9 [17.0, 27.3] | 52.8 [39.9, 64.2] | 47.2 [35.8, 60.1] | both, not separated |
| Own landscapes | third kind of event (`ctx`) | 22 | 1.127 [0.865, 1.380] | 26.9 [18.6, 36.6] | 18.6 [13.8, 23.5] | 54.5 [43.3, 65.4] | 45.5 [34.6, 56.7] | both, not separated |

@@ split_event
| Landscape set | Reading | Bases | Gap, nat per cell | Starting cells lost, % | Cells lost on the way, % | Wrong fitness values, % | Reach, % | Word |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Coupling: strongest | without an event | 25 | 0.738 [0.592, 0.915] | 55.4 [46.8, 63.0] | 26.5 [22.7, 30.8] | 18.1 [13.0, 24.2] | 81.9 [75.8, 87.0] | mainly reach |
| Coupling: strongest | with an event | 21 | 0.629 [0.463, 0.836] | 53.2 [47.5, 58.8] | 22.6 [16.5, 29.6] | 24.2 [17.8, 30.2] | 75.8 [69.8, 82.2] | mainly reach |
| Coupling set at −0.50 | without an event | 25 | 0.984 [0.807, 1.186] | 44.3 [34.0, 54.2] | 28.2 [21.5, 35.2] | 27.4 [21.9, 33.5] | 72.6 [66.5, 78.1] | mainly reach |
| Coupling set at −0.50 | with an event | 23 | 0.910 [0.726, 1.147] | 48.3 [40.6, 55.9] | 25.4 [20.4, 30.4] | 26.3 [20.7, 33.1] | 73.7 [66.9, 79.3] | mainly reach |
| Coupling set at −0.25 | without an event | 25 | 1.183 [1.021, 1.372] | 45.8 [38.8, 52.7] | 26.5 [22.6, 30.9] | 27.7 [22.4, 33.2] | 72.3 [66.8, 77.6] | mainly reach |
| Coupling set at −0.25 | with an event | 25 | 0.883 [0.750, 1.029] | 41.3 [34.3, 48.6] | 27.2 [21.7, 32.9] | 31.5 [26.4, 37.0] | 68.5 [63.0, 73.6] | mainly reach |
| Coupling set at 0 | without an event | 25 | 1.378 [1.200, 1.565] | 35.4 [27.2, 43.6] | 27.9 [21.5, 34.7] | 36.7 [27.8, 47.5] | 63.3 [52.5, 72.2] | mainly reach |
| Coupling set at 0 | with an event | 25 | 1.242 [1.048, 1.450] | 38.0 [31.5, 44.5] | 30.0 [24.7, 35.0] | 32.0 [27.2, 36.8] | 68.0 [63.2, 72.8] | mainly reach |
| Coupling set at +0.25 | without an event | 25 | 1.527 [1.328, 1.750] | 33.5 [25.3, 41.6] | 25.2 [21.3, 29.6] | 41.2 [33.7, 49.2] | 58.8 [50.8, 66.3] | mainly reach |
| Coupling set at +0.25 | with an event | 25 | 1.434 [1.200, 1.709] | 34.2 [26.2, 41.3] | 27.7 [21.1, 34.4] | 38.2 [28.7, 48.1] | 61.8 [51.9, 71.3] | mainly reach |

@@ repair_main
| Landscape set | Median gap [95%] | Repair minus default KARST | in % of the median gap | Repair minus neutral |
| --- | --- | --- | --- | --- |
| Own landscapes | 1.342 [1.118, 1.462] | +0.268 [+0.166, +0.361] better | 20.0 | +0.001 [−0.152, +0.110] not shown to differ |
| Coupling: strongest | 0.590 [0.466, 0.730] | +0.278 [+0.220, +0.299] better | 47.0 | −0.134 [−0.189, −0.093] below |
| Coupling set at −0.50 | 0.900 [0.669, 1.024] | +0.305 [+0.260, +0.384] better | 33.9 | −0.234 [−0.262, −0.160] below |
| Coupling set at −0.25 | 1.091 [0.863, 1.149] | +0.322 [+0.286, +0.383] better | 29.5 | −0.248 [−0.296, −0.209] below |
| Coupling set at 0 | 1.201 [1.076, 1.518] | +0.381 [+0.278, +0.486] better | 31.7 | −0.291 [−0.329, −0.222] below |
| Coupling set at +0.25 | 1.476 [1.238, 1.629] | +0.432 [+0.298, +0.484] better | 29.3 | −0.280 [−0.333, −0.224] below |

@@ values_main
| Landscape set | KARST's values minus equal fitness, same map | in % of the median gap | True values minus equal fitness, same map | Cost of reach, all values equal | in % of the median gap | Reach with true values, median |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | +0.151 [+0.057, +0.230] better | 11.3 | +0.842 [+0.506, +0.950] | +0.444 [+0.275, +0.524] | 33.1 | +0.618 |
| Coupling: strongest | −0.008 [−0.022, +0.002] no difference | −1.3 | +0.081 [+0.054, +0.149] | +0.397 [+0.340, +0.442] | 67.3 | +0.502 |
| Coupling set at −0.50 | −0.009 [−0.044, +0.013] no difference | −1.0 | +0.189 [+0.146, +0.238] | +0.475 [+0.393, +0.648] | 52.7 | +0.616 |
| Coupling set at −0.25 | −0.005 [−0.034, +0.016] no difference | −0.4 | +0.234 [+0.202, +0.320] | +0.557 [+0.485, +0.637] | 51.0 | +0.744 |
| Coupling set at 0 | −0.023 [−0.048, −0.000] no difference | −1.9 | +0.342 [+0.268, +0.406] | +0.630 [+0.528, +0.745] | 52.4 | +0.843 |
| Coupling set at +0.25 | −0.063 [−0.112, +0.051] no difference | −4.2 | +0.493 [+0.419, +0.622] | +0.691 [+0.490, +0.763] | 46.8 | +0.914 |

@@ cmp_day
| Landscape set | Reading | Repair minus default KARST | Repair minus neutral | KARST's values minus equal fitness, same map |
| --- | --- | --- | --- | --- |
| Own landscapes | day 11 | +0.295 [+0.180, +0.351] better | −0.002 [−0.118, +0.135] not shown to differ | +0.093 [+0.003, +0.173] better |
| Own landscapes | day 26 | +0.337 [+0.245, +0.434] better | +0.123 [−0.041, +0.308] not shown to differ | +0.285 [+0.110, +0.392] better |
| Own landscapes | day 70 | +0.140 [+0.086, +0.195] ahead, size open | −0.099 [−0.189, +0.144] not shown to differ | +0.119 [+0.088, +0.315] ahead, size open |
| Coupling: strongest | day 11 | +0.608 [+0.537, +0.715] better | −0.285 [−0.325, −0.228] below | −0.039 [−0.063, +0.005] no difference |
| Coupling: strongest | day 26 | +0.147 [+0.030, +0.209] better | −0.096 [−0.165, −0.018] below | +0.001 [−0.001, +0.012] no difference |
| Coupling: strongest | day 70 | +0.000 [+0.000, +0.000] not decided | −0.000 [−0.001, +0.000] not shown to differ | +0.000 [−0.000, +0.000] not decided |
| Coupling set at −0.50 | day 11 | +0.643 [+0.576, +0.725] better | −0.399 [−0.430, −0.339] below | −0.067 [−0.091, −0.023] no difference |
| Coupling set at −0.50 | day 26 | +0.254 [+0.171, +0.415] better | −0.249 [−0.289, −0.131] below | +0.008 [−0.021, +0.066] no difference |
| Coupling set at −0.50 | day 70 | +0.003 [+0.000, +0.013] ahead, size open | −0.010 [−0.023, −0.000] below | −0.001 [−0.006, +0.000] no difference |
| Coupling set at −0.25 | day 11 | +0.597 [+0.539, +0.671] better | −0.392 [−0.431, −0.341] below | −0.067 [−0.093, −0.028] no difference |
| Coupling set at −0.25 | day 26 | +0.359 [+0.232, +0.449] better | −0.265 [−0.324, −0.120] below | +0.019 [−0.001, +0.075] no difference |
| Coupling set at −0.25 | day 70 | +0.002 [+0.000, +0.013] ahead, size open | −0.022 [−0.076, −0.004] below | +0.000 [−0.004, +0.001] no difference |
| Coupling set at 0 | day 11 | +0.633 [+0.431, +0.767] better | −0.410 [−0.468, −0.377] below | −0.067 [−0.138, −0.036] no difference |
| Coupling set at 0 | day 26 | +0.411 [+0.323, +0.520] better | −0.289 [−0.376, −0.191] below | +0.018 [−0.017, +0.098] no difference |
| Coupling set at 0 | day 70 | +0.024 [+0.004, +0.066] ahead, size open | −0.064 [−0.270, −0.045] below | −0.023 [−0.042, −0.000] behind, size open |
| Coupling set at +0.25 | day 11 | +0.576 [+0.380, +0.822] better | −0.385 [−0.429, −0.260] below | −0.075 [−0.124, −0.032] no difference |
| Coupling set at +0.25 | day 26 | +0.540 [+0.372, +0.609] better | −0.296 [−0.374, −0.128] below | +0.026 [−0.047, +0.134] no difference |
| Coupling set at +0.25 | day 70 | +0.072 [+0.043, +0.127] ahead, size open | −0.177 [−0.327, −0.083] below | −0.060 [−0.107, +0.089] no difference |

@@ cmp_own
| Landscape set | Reading | Repair minus default KARST | Repair minus neutral | KARST's values minus equal fitness, same map |
| --- | --- | --- | --- | --- |
| Own landscapes | rate 1.1e-4 | +0.165 [+0.124, +0.282] better | −0.077 [−0.204, +0.110] not shown to differ | +0.068 [−0.115, +0.151] not decided |
| Own landscapes | rate 4.9e-4 | +0.271 [+0.227, +0.389] better | −0.173 [−0.223, +0.021] not shown to differ | +0.063 [+0.048, +0.229] ahead, size open |
| Own landscapes | rate 2.2e-3 | +0.326 [+0.141, +0.412] better | +0.343 [+0.001, +0.623] above | +0.517 [+0.230, +0.582] better |
| Own landscapes | event on scattered single karyotypes | +0.179 [+0.063, +0.380] better | +0.171 [+0.047, +0.323] above | +0.328 [+0.267, +0.451] better |
| Own landscapes | event on a chromosome | +0.243 [+0.166, +0.307] better | −0.193 [−0.354, −0.032] below | −0.009 [−0.088, −0.000] no difference |
| Own landscapes | third kind of event (`ctx`) | +0.191 [+0.131, +0.303] better | −0.143 [−0.277, −0.036] below | −0.018 [−0.067, −0.001] no difference |

@@ cmp_event
| Landscape set | Reading | Repair minus default KARST | Repair minus neutral | KARST's values minus equal fitness, same map |
| --- | --- | --- | --- | --- |
| Coupling: strongest | without an event | +0.307 [+0.248, +0.387] better | −0.123 [−0.173, −0.098] below | +0.002 [−0.016, +0.006] no difference |
| Coupling: strongest | with an event | +0.198 [+0.135, +0.247] better | −0.112 [−0.179, −0.082] below | −0.027 [−0.051, −0.008] no difference |
| Coupling set at −0.50 | without an event | +0.296 [+0.227, +0.405] better | −0.243 [−0.280, −0.163] below | −0.022 [−0.029, +0.017] no difference |
| Coupling set at −0.50 | with an event | +0.296 [+0.208, +0.358] better | −0.202 [−0.252, −0.149] below | −0.016 [−0.049, −0.008] no difference |
| Coupling set at −0.25 | without an event | +0.385 [+0.315, +0.462] better | −0.279 [−0.326, −0.203] below | −0.004 [−0.042, +0.011] no difference |
| Coupling set at −0.25 | with an event | +0.230 [+0.198, +0.276] better | −0.196 [−0.254, −0.129] below | −0.036 [−0.062, −0.002] no difference |
| Coupling set at 0 | without an event | +0.418 [+0.319, +0.454] better | −0.339 [−0.362, −0.236] below | −0.046 [−0.071, +0.020] no difference |
| Coupling set at 0 | with an event | +0.335 [+0.285, +0.461] better | −0.224 [−0.278, −0.189] below | −0.038 [−0.086, +0.020] no difference |
| Coupling set at +0.25 | without an event | +0.388 [+0.194, +0.558] better | −0.314 [−0.378, −0.249] below | −0.084 [−0.150, −0.033] behind, size open |
| Coupling set at +0.25 | with an event | +0.384 [+0.202, +0.511] better | −0.249 [−0.287, −0.186] below | −0.037 [−0.063, +0.100] no difference |

@@ data
| Landscape set | Data sets in the set | With a forecast of default KARST | Left out | Units | Counted | Truth not valid | Bases |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 1,502 | 1,296 | 206 | 3,888 | 3,888 | 0 | 23 |
| Coupling: strongest | 540 | 287 | 253 | 861 | 846 | 15 | 25 |
| Coupling set at −0.50 | 540 | 378 | 162 | 1,134 | 1,119 | 15 | 25 |
| Coupling set at −0.25 | 540 | 420 | 120 | 1,260 | 1,256 | 4 | 25 |
| Coupling set at 0 | 540 | 454 | 86 | 1,362 | 1,362 | 0 | 25 |
| Coupling set at +0.25 | 540 | 473 | 67 | 1,419 | 1,419 | 0 | 25 |

@@ negative
| Landscape set | Bases | Bases where the part is below 0: starting cells lost | cells lost on the way | wrong values | Units | Units where the part is below 0: starting cells lost | cells lost on the way | wrong values | Units with a gap below 0 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 23 | 0 | 0 | 0 | 3,888 | 697 | 918 | 67 | 67 |
| Coupling: strongest | 25 | 0 | 0 | 0 | 846 | 73 | 20 | 3 | 0 |
| Coupling set at −0.50 | 25 | 0 | 0 | 0 | 1,119 | 146 | 25 | 2 | 2 |
| Coupling set at −0.25 | 25 | 0 | 0 | 0 | 1,256 | 186 | 46 | 6 | 0 |
| Coupling set at 0 | 25 | 0 | 0 | 0 | 1,362 | 243 | 43 | 7 | 1 |
| Coupling set at +0.25 | 25 | 0 | 0 | 0 | 1,419 | 294 | 82 | 9 | 1 |

@@ differs
| Landscape set | Reading | About | Word of the set | Word of the reading |
| --- | --- | --- | --- | --- |
| Own landscapes | day 11 | the split | both, not separated | mainly reach |
| Own landscapes | rate 1.1e-4 | the split | both, not separated | mainly values |
| Own landscapes | rate 2.2e-3 | the split | both, not separated | mainly reach |
| Coupling: strongest | day 70 | the split | mainly reach | both, not separated |
| Coupling: strongest | alfak's simulator | the split | mainly reach | not read |
| Coupling set at −0.50 | day 70 | the split | mainly reach | both, not separated |
| Coupling set at −0.50 | alfak's simulator | the split | mainly reach | not read |
| Coupling set at −0.25 | day 70 | the split | mainly reach | both, not separated |
| Coupling set at −0.25 | alfak's simulator | the split | mainly reach | not read |
| Coupling set at 0 | day 70 | the split | mainly reach | both, not separated |
| Coupling set at 0 | alfak's simulator | the split | mainly reach | not read |
| Coupling set at +0.25 | day 70 | the split | mainly reach | both, not separated |
| Coupling set at +0.25 | 15 old bases | the split | mainly reach | both, not separated |
| Coupling set at +0.25 | alfak's simulator | the split | mainly reach | not read |
| Own landscapes | day 70 | repair against default KARST | better | ahead, size open |
| Coupling: strongest | day 70 | repair against default KARST | better | not decided |
| Coupling: strongest | alfak's simulator | repair against default KARST | better | not read |
| Coupling set at −0.50 | day 70 | repair against default KARST | better | ahead, size open |
| Coupling set at −0.50 | alfak's simulator | repair against default KARST | better | not read |
| Coupling set at −0.25 | day 70 | repair against default KARST | better | ahead, size open |
| Coupling set at −0.25 | alfak's simulator | repair against default KARST | better | not read |
| Coupling set at 0 | day 70 | repair against default KARST | better | ahead, size open |
| Coupling set at 0 | alfak's simulator | repair against default KARST | better | not read |
| Coupling set at +0.25 | day 70 | repair against default KARST | better | ahead, size open |
| Coupling set at +0.25 | alfak's simulator | repair against default KARST | better | not read |
| Own landscapes | rate 2.2e-3 | repair against neutral | not shown to differ | above |
| Own landscapes | event on scattered single karyotypes | repair against neutral | not shown to differ | above |
| Own landscapes | event on a chromosome | repair against neutral | not shown to differ | below |
| Own landscapes | third kind of event (`ctx`) | repair against neutral | not shown to differ | below |
| Coupling: strongest | day 70 | repair against neutral | below | not shown to differ |
| Coupling: strongest | alfak's simulator | repair against neutral | below | not read |
| Coupling set at −0.50 | alfak's simulator | repair against neutral | below | not read |
| Coupling set at −0.25 | alfak's simulator | repair against neutral | below | not read |
| Coupling set at 0 | alfak's simulator | repair against neutral | below | not read |
| Coupling set at +0.25 | alfak's simulator | repair against neutral | below | not read |
| Own landscapes | day 70 | KARST's values against equal fitness | better | ahead, size open |
| Own landscapes | rate 1.1e-4 | KARST's values against equal fitness | better | not decided |
| Own landscapes | rate 4.9e-4 | KARST's values against equal fitness | better | ahead, size open |
| Own landscapes | event on a chromosome | KARST's values against equal fitness | better | no difference |
| Own landscapes | third kind of event (`ctx`) | KARST's values against equal fitness | better | no difference |
| Own landscapes | alfak's simulator | KARST's values against equal fitness | better | not decided |
| Coupling: strongest | day 70 | KARST's values against equal fitness | no difference | not decided |
| Coupling: strongest | alfak's simulator | KARST's values against equal fitness | no difference | not read |
| Coupling set at −0.50 | alfak's simulator | KARST's values against equal fitness | no difference | not read |
| Coupling set at −0.25 | alfak's simulator | KARST's values against equal fitness | no difference | not read |
| Coupling set at 0 | day 70 | KARST's values against equal fitness | no difference | behind, size open |
| Coupling set at 0 | alfak's simulator | KARST's values against equal fitness | no difference | not read |
| Coupling set at +0.25 | without an event | KARST's values against equal fitness | no difference | behind, size open |
| Coupling set at +0.25 | 15 old bases | KARST's values against equal fitness | no difference | not decided |
| Coupling set at +0.25 | alfak's simulator | KARST's values against equal fitness | no difference | not read |

@@ app_split
| Set | Reading | Units | Bases | Gap | Means of the parts | Starting cells lost, % | Cells lost on the way, % | Wrong values, % | Reach, % | Medians of the parts; of the gap | Word |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | all days | 3888 | 23 | 1.291 [1.126, 1.447] | +0.466; +0.207; +0.618 | 36.1 [26.8, 46.5] | 16.0 [12.5, 19.7] | 47.9 [36.6, 58.4] | 52.1 [41.6, 63.4] | +0.415; +0.212; +0.469; 1.342 | both, not separated |
| Own landscapes | day 11 | 1296 | 23 | 0.670 [0.558, 0.787] | +0.340; +0.116; +0.213 | 50.8 [44.2, 58.0] | 17.4 [12.4, 21.7] | 31.8 [26.2, 38.8] | 68.2 [61.2, 73.8] | +0.308; +0.073; +0.221; 0.536 | mainly reach |
| Own landscapes | day 26 | 1296 | 23 | 1.233 [1.034, 1.451] | +0.543; +0.196; +0.495 | 44.0 [34.3, 54.3] | 15.9 [11.4, 20.2] | 40.1 [30.1, 50.8] | 59.9 [49.2, 69.9] | +0.435; +0.179; +0.371; 1.164 | both, not separated |
| Own landscapes | day 70 | 1296 | 23 | 1.969 [1.607, 2.354] | +0.515; +0.308; +1.146 | 26.1 [16.8, 37.8] | 15.7 [11.4, 20.7] | 58.2 [45.3, 68.8] | 41.8 [31.2, 54.7] | +0.395; +0.299; +0.838; 1.670 | both, not separated |
| Own landscapes | rate 1.1e-4 | 1773 | 8 | 1.435 [1.197, 1.659] | +0.233; +0.200; +1.002 | 16.2 [9.9, 22.6] | 13.9 [9.9, 18.5] | 69.9 [61.4, 78.8] | 30.1 [21.2, 38.6] | +0.218; +0.213; +1.013; 1.496 | mainly values |
| Own landscapes | rate 4.9e-4 | 1374 | 7 | 1.361 [1.200, 1.521] | +0.477; +0.284; +0.600 | 35.0 [26.4, 42.9] | 20.9 [15.9, 27.1] | 44.1 [33.0, 55.8] | 55.9 [44.2, 67.0] | +0.473; +0.266; +0.467; 1.377 | both, not separated |
| Own landscapes | rate 2.2e-3 | 741 | 8 | 1.085 [0.761, 1.410] | +0.690; +0.146; +0.249 | 63.6 [50.6, 74.2] | 13.5 [4.8, 20.7] | 23.0 [12.5, 36.9] | 77.0 [63.1, 87.5] | +0.643; +0.069; +0.236; 1.152 | mainly reach |
| Own landscapes | event on scattered single karyotypes | 1560 | 23 | 1.288 [0.992, 1.602] | +0.560; +0.148; +0.580 | 43.5 [28.5, 57.3] | 11.5 [7.1, 16.7] | 45.0 [29.8, 61.4] | 55.0 [38.6, 70.2] | +0.349; +0.092; +0.388; 1.123 | both, not separated |
| Own landscapes | event on a chromosome | 1146 | 21 | 1.159 [0.884, 1.424] | +0.293; +0.254; +0.611 | 25.3 [17.4, 34.1] | 21.9 [17.0, 27.3] | 52.8 [39.9, 64.2] | 47.2 [35.8, 60.1] | +0.248; +0.270; +0.523; 1.352 | both, not separated |
| Own landscapes | third kind of event (`ctx`) | 1182 | 22 | 1.127 [0.865, 1.380] | +0.304; +0.209; +0.614 | 26.9 [18.6, 36.6] | 18.6 [13.8, 23.5] | 54.5 [43.3, 65.4] | 45.5 [34.6, 56.7] | +0.253; +0.212; +0.588; 1.328 | both, not separated |
| Own landscapes | KARST's simulator | 2946 | 23 | 1.298 [1.128, 1.459] | +0.472; +0.209; +0.618 | 36.3 [26.3, 46.5] | 16.1 [12.6, 19.8] | 47.6 [36.7, 58.3] | 52.4 [41.7, 63.3] | +0.329; +0.197; +0.480; 1.360 | both, not separated |
| Own landscapes | alfak's simulator | 942 | 7 | 1.375 [1.096, 1.643] | +0.406; +0.180; +0.789 | 29.5 [15.9, 50.2] | 13.1 [7.9, 17.8] | 57.4 [38.3, 70.8] | 42.6 [29.2, 61.7] | +0.315; +0.182; +0.800; 1.394 | both, not separated |
| Coupling: strongest | all days | 846 | 25 | 0.687 [0.548, 0.856] | +0.374; +0.177; +0.136 | 54.4 [49.0, 59.6] | 25.8 [22.7, 29.7] | 19.8 [15.2, 25.3] | 80.2 [74.7, 84.8] | +0.354; +0.148; +0.107; 0.590 | mainly reach |
| Coupling: strongest | day 11 | 287 | 25 | 1.279 [1.147, 1.419] | +0.770; +0.304; +0.205 | 60.2 [57.0, 63.1] | 23.7 [20.8, 27.0] | 16.0 [13.7, 18.6] | 84.0 [81.4, 86.3] | +0.753; +0.300; +0.217; 1.217 | mainly reach |
| Coupling: strongest | day 26 | 284 | 25 | 0.632 [0.392, 0.902] | +0.314; +0.182; +0.137 | 49.7 [40.9, 56.0] | 28.7 [23.3, 36.3] | 21.6 [17.7, 25.5] | 78.4 [74.5, 82.3] | +0.147; +0.124; +0.067; 0.427 | mainly reach |
| Coupling: strongest | day 70 | 275 | 25 | 0.117 [0.004, 0.318] | +0.016; +0.037; +0.063 | 14.0 [1.5, 38.3] | 31.9 [27.5, 83.4] | 54.0 [13.0, 60.7] | 46.0 [39.3, 87.0] | +0.000; +0.000; +0.000; 0.000 | both, not separated |
| Coupling: strongest | without an event | 528 | 25 | 0.738 [0.592, 0.915] | +0.409; +0.196; +0.134 | 55.4 [46.8, 63.0] | 26.5 [22.7, 30.8] | 18.1 [13.0, 24.2] | 81.9 [75.8, 87.0] | +0.359; +0.155; +0.080; 0.635 | mainly reach |
| Coupling: strongest | with an event | 318 | 21 | 0.629 [0.463, 0.836] | +0.335; +0.142; +0.152 | 53.2 [47.5, 58.8] | 22.6 [16.5, 29.6] | 24.2 [17.8, 30.2] | 75.8 [69.8, 82.2] | +0.309; +0.129; +0.112; 0.515 | mainly reach |
| Coupling: strongest | 15 old bases | 537 | 15 | 0.718 [0.503, 0.974] | +0.364; +0.205; +0.150 | 50.7 [44.7, 57.6] | 28.5 [24.4, 34.3] | 20.9 [13.8, 28.5] | 79.1 [71.5, 86.2] | +0.354; +0.152; +0.088; 0.590 | mainly reach |
| Coupling: strongest | 10 new bases | 309 | 10 | 0.640 [0.514, 0.789] | +0.389; +0.135; +0.115 | 60.8 [54.9, 65.3] | 21.2 [17.6, 25.2] | 18.0 [14.6, 21.8] | 82.0 [78.2, 85.4] | +0.343; +0.117; +0.131; 0.597 | mainly reach |
| Coupling: strongest | KARST's simulator | 711 | 25 | 0.670 [0.527, 0.845] | +0.363; +0.169; +0.139 | 54.1 [48.3, 59.8] | 25.1 [21.8, 29.4] | 20.7 [16.0, 26.3] | 79.3 [73.7, 84.0] | +0.306; +0.142; +0.107; 0.557 | mainly reach |
| Coupling: strongest | alfak's simulator | 135 | 5 | 0.813 [no interval] | +0.452; +0.243; +0.118 | 55.6 [no interval] | 29.9 [no interval] | 14.5 [no interval] | 85.5 [no interval] | +0.431; +0.186; +0.104; 0.685 | not read |
| Coupling set at −0.50 | all days | 1119 | 25 | 0.960 [0.808, 1.131] | +0.444; +0.261; +0.255 | 46.3 [39.7, 52.6] | 27.2 [22.4, 32.4] | 26.5 [22.9, 29.8] | 73.5 [70.2, 77.1] | +0.404; +0.239; +0.194; 0.900 | mainly reach |
| Coupling set at −0.50 | day 11 | 378 | 25 | 1.464 [1.344, 1.589] | +0.787; +0.362; +0.315 | 53.8 [48.3, 58.9] | 24.7 [20.6, 29.1] | 21.5 [18.9, 24.2] | 78.5 [75.8, 81.1] | +0.755; +0.346; +0.289; 1.411 | mainly reach |
| Coupling set at −0.50 | day 26 | 374 | 25 | 1.113 [0.858, 1.399] | +0.452; +0.335; +0.327 | 40.6 [30.7, 49.4] | 30.1 [23.3, 37.1] | 29.3 [24.7, 33.8] | 70.7 [66.2, 75.3] | +0.307; +0.283; +0.308; 1.104 | mainly reach |
| Coupling set at −0.50 | day 70 | 367 | 25 | 0.285 [0.096, 0.534] | +0.083; +0.083; +0.119 | 29.2 [11.7, 43.1] | 29.0 [17.5, 39.5] | 41.8 [36.2, 51.8] | 58.2 [48.2, 63.8] | +0.001; +0.011; +0.020; 0.058 | both, not separated |
| Coupling set at −0.50 | without an event | 603 | 25 | 0.984 [0.807, 1.186] | +0.436; +0.278; +0.270 | 44.3 [34.0, 54.2] | 28.2 [21.5, 35.2] | 27.4 [21.9, 33.5] | 72.6 [66.5, 78.1] | +0.341; +0.219; +0.219; 0.858 | mainly reach |
| Coupling set at −0.50 | with an event | 516 | 23 | 0.910 [0.726, 1.147] | +0.440; +0.231; +0.239 | 48.3 [40.6, 55.9] | 25.4 [20.4, 30.4] | 26.3 [20.7, 33.1] | 73.7 [66.9, 79.3] | +0.402; +0.195; +0.175; 0.831 | mainly reach |
| Coupling set at −0.50 | 15 old bases | 741 | 15 | 1.049 [0.817, 1.292] | +0.484; +0.293; +0.272 | 46.1 [37.0, 54.4] | 28.0 [22.2, 34.3] | 25.9 [20.5, 30.7] | 74.1 [69.3, 79.5] | +0.409; +0.259; +0.192; 1.002 | mainly reach |
| Coupling set at −0.50 | 10 new bases | 378 | 10 | 0.827 [0.700, 0.985] | +0.385; +0.214; +0.229 | 46.5 [37.9, 54.6] | 25.8 [18.4, 34.6] | 27.6 [24.8, 30.8] | 72.4 [69.2, 75.2] | +0.313; +0.193; +0.202; 0.771 | mainly reach |
| Coupling set at −0.50 | KARST's simulator | 903 | 25 | 0.987 [0.804, 1.193] | +0.489; +0.251; +0.247 | 49.5 [41.2, 56.9] | 25.5 [20.2, 31.5] | 25.0 [21.4, 28.7] | 75.0 [71.3, 78.6] | +0.404; +0.218; +0.192; 0.876 | mainly reach |
| Coupling set at −0.50 | alfak's simulator | 216 | 5 | 1.119 [no interval] | +0.485; +0.320; +0.314 | 43.4 [no interval] | 28.6 [no interval] | 28.0 [no interval] | 72.0 [no interval] | +0.517; +0.279; +0.224; 1.083 | not read |
| Coupling set at −0.25 | all days | 1256 | 25 | 1.054 [0.925, 1.190] | +0.469; +0.280; +0.305 | 44.4 [39.1, 50.2] | 26.6 [23.5, 30.2] | 29.0 [24.5, 33.5] | 71.0 [66.5, 75.5] | +0.410; +0.269; +0.287; 1.091 | mainly reach |
| Coupling set at −0.25 | day 11 | 420 | 25 | 1.438 [1.306, 1.568] | +0.754; +0.345; +0.339 | 52.5 [47.7, 57.2] | 24.0 [21.2, 27.1] | 23.6 [20.6, 26.6] | 76.4 [73.4, 79.4] | +0.688; +0.331; +0.355; 1.426 | mainly reach |
| Coupling set at −0.25 | day 26 | 419 | 25 | 1.276 [1.083, 1.469] | +0.529; +0.366; +0.381 | 41.5 [36.2, 47.1] | 28.7 [25.3, 32.6] | 29.8 [25.9, 33.7] | 70.2 [66.3, 74.1] | +0.520; +0.337; +0.356; 1.356 | mainly reach |
| Coupling set at −0.25 | day 70 | 417 | 25 | 0.441 [0.174, 0.764] | +0.118; +0.129; +0.195 | 26.7 [16.4, 36.9] | 29.1 [18.9, 46.8] | 44.2 [30.7, 54.2] | 55.8 [45.8, 69.3] | +0.009; +0.029; +0.022; 0.090 | both, not separated |
| Coupling set at −0.25 | without an event | 684 | 25 | 1.183 [1.021, 1.372] | +0.542; +0.313; +0.328 | 45.8 [38.8, 52.7] | 26.5 [22.6, 30.9] | 27.7 [22.4, 33.2] | 72.3 [66.8, 77.6] | +0.480; +0.273; +0.265; 1.102 | mainly reach |
| Coupling set at −0.25 | with an event | 572 | 25 | 0.883 [0.750, 1.029] | +0.365; +0.240; +0.278 | 41.3 [34.3, 48.6] | 27.2 [21.7, 32.9] | 31.5 [26.4, 37.0] | 68.5 [63.0, 73.6] | +0.269; +0.209; +0.240; 0.740 | mainly reach |
| Coupling set at −0.25 | 15 old bases | 846 | 15 | 1.147 [0.962, 1.348] | +0.501; +0.302; +0.345 | 43.7 [38.5, 48.9] | 26.3 [23.7, 29.2] | 30.0 [24.4, 35.9] | 70.0 [64.1, 75.6] | +0.437; +0.317; +0.290; 1.135 | mainly reach |
| Coupling set at −0.25 | 10 new bases | 410 | 10 | 0.915 [0.798, 1.029] | +0.420; +0.249; +0.247 | 45.9 [33.7, 58.6] | 27.2 [19.5, 35.5] | 27.0 [20.2, 33.1] | 73.0 [66.9, 79.8] | +0.343; +0.188; +0.269; 0.911 | mainly reach |
| Coupling set at −0.25 | KARST's simulator | 1040 | 25 | 1.074 [0.923, 1.237] | +0.499; +0.282; +0.293 | 46.4 [40.8, 52.2] | 26.3 [23.1, 29.9] | 27.3 [23.4, 30.9] | 72.7 [69.1, 76.6] | +0.418; +0.235; +0.287; 0.964 | mainly reach |
| Coupling set at −0.25 | alfak's simulator | 216 | 5 | 1.139 [no interval] | +0.312; +0.347; +0.480 | 27.4 [no interval] | 30.5 [no interval] | 42.1 [no interval] | 57.9 [no interval] | +0.409; +0.380; +0.280; 1.078 | not read |
| Coupling set at 0 | all days | 1362 | 25 | 1.318 [1.153, 1.488] | +0.486; +0.379; +0.454 | 36.8 [31.5, 42.3] | 28.8 [23.5, 34.0] | 34.4 [29.0, 40.9] | 65.6 [59.1, 71.0] | +0.498; +0.345; +0.377; 1.201 | mainly reach |
| Coupling set at 0 | day 11 | 454 | 25 | 1.468 [1.352, 1.590] | +0.720; +0.378; +0.371 | 49.0 [43.6, 54.2] | 25.7 [21.9, 29.6] | 25.3 [22.1, 28.7] | 74.7 [71.3, 77.9] | +0.646; +0.359; +0.366; 1.418 | mainly reach |
| Coupling set at 0 | day 26 | 454 | 25 | 1.647 [1.444, 1.863] | +0.605; +0.505; +0.537 | 36.7 [30.8, 43.1] | 30.6 [24.7, 36.6] | 32.6 [27.9, 38.5] | 67.4 [61.5, 72.1] | +0.515; +0.458; +0.510; 1.692 | mainly reach |
| Coupling set at 0 | day 70 | 454 | 25 | 0.839 [0.522, 1.190] | +0.132; +0.255; +0.452 | 15.7 [9.5, 22.3] | 30.3 [21.3, 40.3] | 53.9 [43.4, 65.9] | 46.1 [34.1, 56.6] | +0.046; +0.134; +0.200; 0.375 | both, not separated |
| Coupling set at 0 | without an event | 708 | 25 | 1.378 [1.200, 1.565] | +0.488; +0.384; +0.505 | 35.4 [27.2, 43.6] | 27.9 [21.5, 34.7] | 36.7 [27.8, 47.5] | 63.3 [52.5, 72.2] | +0.437; +0.358; +0.361; 1.234 | mainly reach |
| Coupling set at 0 | with an event | 654 | 25 | 1.242 [1.048, 1.450] | +0.471; +0.373; +0.398 | 38.0 [31.5, 44.5] | 30.0 [24.7, 35.0] | 32.0 [27.2, 36.8] | 68.0 [63.2, 72.8] | +0.379; +0.348; +0.350; 1.127 | mainly reach |
| Coupling set at 0 | 15 old bases | 918 | 15 | 1.423 [1.210, 1.640] | +0.507; +0.379; +0.538 | 35.6 [28.3, 43.3] | 26.6 [20.1, 33.1] | 37.8 [30.3, 47.0] | 62.2 [53.0, 69.7] | +0.498; +0.370; +0.384; 1.284 | mainly reach |
| Coupling set at 0 | 10 new bases | 444 | 10 | 1.160 [0.932, 1.406] | +0.453; +0.380; +0.328 | 39.0 [33.3, 45.3] | 32.7 [25.8, 40.1] | 28.2 [24.2, 33.3] | 71.8 [66.7, 75.8] | +0.401; +0.323; +0.326; 1.190 | mainly reach |
| Coupling set at 0 | KARST's simulator | 1125 | 25 | 1.316 [1.148, 1.492] | +0.485; +0.384; +0.448 | 36.8 [31.6, 42.4] | 29.2 [23.8, 34.6] | 34.0 [28.7, 40.8] | 66.0 [59.2, 71.3] | +0.408; +0.358; +0.370; 1.198 | mainly reach |
| Coupling set at 0 | alfak's simulator | 237 | 5 | 1.374 [no interval] | +0.466; +0.376; +0.532 | 33.9 [no interval] | 27.3 [no interval] | 38.7 [no interval] | 61.3 [no interval] | +0.536; +0.356; +0.409; 1.296 | not read |
| Coupling set at +0.25 | all days | 1419 | 25 | 1.495 [1.358, 1.638] | +0.505; +0.392; +0.597 | 33.8 [27.5, 39.7] | 26.3 [22.4, 30.5] | 39.9 [33.7, 46.6] | 60.1 [53.4, 66.3] | +0.545; +0.368; +0.522; 1.476 | mainly reach |
| Coupling set at +0.25 | day 11 | 473 | 25 | 1.352 [1.184, 1.514] | +0.673; +0.296; +0.383 | 49.8 [45.0, 53.9] | 21.9 [19.7, 24.0] | 28.3 [25.0, 32.3] | 71.7 [67.7, 75.0] | +0.669; +0.298; +0.374; 1.429 | mainly reach |
| Coupling set at +0.25 | day 26 | 473 | 25 | 1.760 [1.583, 1.942] | +0.682; +0.442; +0.636 | 38.7 [32.5, 44.3] | 25.1 [21.8, 28.7] | 36.1 [31.2, 41.7] | 63.9 [58.3, 68.8] | +0.716; +0.450; +0.582; 1.710 | mainly reach |
| Coupling set at +0.25 | day 70 | 473 | 25 | 1.372 [1.077, 1.687] | +0.161; +0.439; +0.772 | 11.7 [7.0, 18.1] | 32.0 [22.4, 43.2] | 56.3 [45.0, 65.7] | 43.7 [34.3, 55.0] | +0.098; +0.293; +0.667; 1.255 | both, not separated |
| Coupling set at +0.25 | without an event | 714 | 25 | 1.527 [1.328, 1.750] | +0.512; +0.385; +0.629 | 33.5 [25.3, 41.6] | 25.2 [21.3, 29.6] | 41.2 [33.7, 49.2] | 58.8 [50.8, 66.3] | +0.445; +0.353; +0.480; 1.357 | mainly reach |
| Coupling set at +0.25 | with an event | 705 | 25 | 1.434 [1.200, 1.709] | +0.490; +0.397; +0.547 | 34.2 [26.2, 41.3] | 27.7 [21.1, 34.4] | 38.2 [28.7, 48.1] | 61.8 [51.9, 71.3] | +0.443; +0.326; +0.516; 1.254 | mainly reach |
| Coupling set at +0.25 | 15 old bases | 942 | 15 | 1.523 [1.357, 1.713] | +0.467; +0.383; +0.674 | 30.6 [21.9, 39.2] | 25.1 [21.9, 28.8] | 44.2 [36.6, 52.6] | 55.8 [47.4, 63.4] | +0.456; +0.353; +0.694; 1.476 | both, not separated |
| Coupling set at +0.25 | 10 new bases | 477 | 10 | 1.452 [1.245, 1.700] | +0.563; +0.406; +0.482 | 38.8 [32.2, 44.3] | 28.0 [19.4, 36.5] | 33.2 [25.1, 41.7] | 66.8 [58.3, 74.9] | +0.617; +0.368; +0.490; 1.398 | mainly reach |
| Coupling set at +0.25 | KARST's simulator | 1179 | 25 | 1.493 [1.361, 1.637] | +0.496; +0.388; +0.609 | 33.2 [26.5, 39.4] | 26.0 [21.6, 30.7] | 40.8 [34.3, 47.6] | 59.2 [52.4, 65.7] | +0.528; +0.366; +0.555; 1.484 | mainly reach |
| Coupling set at +0.25 | alfak's simulator | 240 | 5 | 1.384 [no interval] | +0.577; +0.368; +0.439 | 41.7 [no interval] | 26.6 [no interval] | 31.7 [no interval] | 68.3 [no interval] | +0.562; +0.266; +0.381; 1.108 | not read |

@@ app_cmp
| Set | Reading | Median gap | Repair minus default KARST | Repair minus neutral | KARST's values minus equal fitness, same map | Cost of reach, all values equal | True values minus equal fitness, same map |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | all days | 1.342 [1.118, 1.462] | +0.268 [+0.166, +0.361] better | +0.001 [−0.152, +0.110] not shown to differ | +0.151 [+0.057, +0.230] better | +0.444 [+0.275, +0.524] | +0.842 [+0.506, +0.950] |
| Own landscapes | day 11 | 0.536 [0.497, 0.799] | +0.295 [+0.180, +0.351] better | −0.002 [−0.118, +0.135] not shown to differ | +0.093 [+0.003, +0.173] better | +0.375 [+0.207, +0.515] | +0.296 [+0.214, +0.339] |
| Own landscapes | day 26 | 1.164 [0.994, 1.373] | +0.337 [+0.245, +0.434] better | +0.123 [−0.041, +0.308] not shown to differ | +0.285 [+0.110, +0.392] better | +0.453 [+0.329, +0.635] | +0.825 [+0.522, +1.045] |
| Own landscapes | day 70 | 1.670 [1.450, 2.422] | +0.140 [+0.086, +0.195] ahead, size open | −0.099 [−0.189, +0.144] not shown to differ | +0.119 [+0.088, +0.315] ahead, size open | +0.348 [+0.263, +0.478] | +1.144 [+0.993, +1.581] |
| Own landscapes | rate 1.1e-4 | 1.496 [0.973, 1.793] | +0.165 [+0.124, +0.282] better | −0.077 [−0.204, +0.110] not shown to differ | +0.068 [−0.115, +0.151] not decided | +0.276 [+0.253, +0.417] | +1.068 [+0.588, +1.357] |
| Own landscapes | rate 4.9e-4 | 1.377 [1.118, 1.575] | +0.271 [+0.227, +0.389] better | −0.173 [−0.223, +0.021] not shown to differ | +0.063 [+0.048, +0.229] ahead, size open | +0.524 [+0.476, +0.658] | +0.695 [+0.420, +0.842] |
| Own landscapes | rate 2.2e-3 | 1.152 [0.724, 1.417] | +0.326 [+0.141, +0.412] better | +0.343 [+0.001, +0.623] above | +0.517 [+0.230, +0.582] better | +0.515 [+0.194, +0.622] | +0.809 [+0.353, +1.028] |
| Own landscapes | event on scattered single karyotypes | 1.123 [0.837, 1.884] | +0.179 [+0.063, +0.380] better | +0.171 [+0.047, +0.323] above | +0.328 [+0.267, +0.451] better | +0.263 [+0.121, +0.459] | +0.921 [+0.630, +1.170] |
| Own landscapes | event on a chromosome | 1.352 [1.007, 1.444] | +0.243 [+0.166, +0.307] better | −0.193 [−0.354, −0.032] below | −0.009 [−0.088, −0.000] no difference | +0.394 [+0.199, +0.491] | +0.472 [+0.201, +0.846] |
| Own landscapes | third kind of event (`ctx`) | 1.328 [1.001, 1.528] | +0.191 [+0.131, +0.303] better | −0.143 [−0.277, −0.036] below | −0.018 [−0.067, −0.001] no difference | +0.344 [+0.215, +0.527] | +0.573 [+0.202, +1.019] |
| Own landscapes | KARST's simulator | 1.360 [1.048, 1.533] | +0.259 [+0.149, +0.361] better | −0.001 [−0.152, +0.110] not shown to differ | +0.165 [+0.098, +0.230] better | +0.444 [+0.265, +0.524] | +0.842 [+0.588, +0.950] |
| Own landscapes | alfak's simulator | 1.394 [0.878, 1.809] | +0.216 [+0.168, +0.277] better | +0.003 [−0.239, +0.168] not shown to differ | +0.138 [−0.107, +0.288] not decided | +0.328 [+0.296, +0.432] | +0.963 [+0.519, +1.312] |
| Coupling: strongest | all days | 0.590 [0.466, 0.730] | +0.278 [+0.220, +0.299] better | −0.134 [−0.189, −0.093] below | −0.008 [−0.022, +0.002] no difference | +0.397 [+0.340, +0.442] | +0.081 [+0.054, +0.149] |
| Coupling: strongest | day 11 | 1.217 [1.097, 1.429] | +0.608 [+0.537, +0.715] better | −0.285 [−0.325, −0.228] below | −0.039 [−0.063, +0.005] no difference | +0.898 [+0.756, +0.962] | +0.132 [+0.102, +0.229] |
| Coupling: strongest | day 26 | 0.427 [0.111, 0.866] | +0.147 [+0.030, +0.209] better | −0.096 [−0.165, −0.018] below | +0.001 [−0.001, +0.012] no difference | +0.238 [+0.049, +0.396] | +0.080 [+0.018, +0.224] |
| Coupling: strongest | day 70 | 0.000 [0.000, 0.002] | +0.000 [+0.000, +0.000] not decided | −0.000 [−0.001, +0.000] not shown to differ | +0.000 [−0.000, +0.000] not decided | +0.000 [+0.000, +0.001] | +0.000 [+0.000, +0.000] |
| Coupling: strongest | without an event | 0.635 [0.538, 0.770] | +0.307 [+0.248, +0.387] better | −0.123 [−0.173, −0.098] below | +0.002 [−0.016, +0.006] no difference | +0.439 [+0.364, +0.525] | +0.091 [+0.042, +0.132] |
| Coupling: strongest | with an event | 0.515 [0.410, 0.636] | +0.198 [+0.135, +0.247] better | −0.112 [−0.179, −0.082] below | −0.027 [−0.051, −0.008] no difference | +0.310 [+0.219, +0.407] | +0.083 [+0.061, +0.106] |
| Coupling: strongest | 15 old bases | 0.590 [0.436, 0.743] | +0.282 [+0.215, +0.299] better | −0.134 [−0.157, −0.093] below | −0.008 [−0.033, +0.006] no difference | +0.397 [+0.340, +0.437] | +0.070 [+0.036, +0.149] |
| Coupling: strongest | 10 new bases | 0.597 [0.456, 0.741] | +0.263 [+0.215, +0.387] better | −0.146 [−0.219, −0.083] below | −0.005 [−0.026, +0.013] no difference | +0.393 [+0.315, +0.549] | +0.101 [+0.050, +0.164] |
| Coupling: strongest | KARST's simulator | 0.557 [0.456, 0.687] | +0.248 [+0.215, +0.295] better | −0.109 [−0.189, −0.091] below | −0.008 [−0.022, +0.002] no difference | +0.351 [+0.315, +0.442] | +0.094 [+0.054, +0.156] |
| Coupling: strongest | alfak's simulator | 0.685 [no interval] | +0.326 [no interval] not read | −0.192 [no interval] not read | −0.033 [no interval] not read | +0.464 [no interval] | +0.067 [no interval] |
| Coupling set at −0.50 | all days | 0.900 [0.669, 1.024] | +0.305 [+0.260, +0.384] better | −0.234 [−0.262, −0.160] below | −0.009 [−0.044, +0.013] no difference | +0.475 [+0.393, +0.648] | +0.189 [+0.146, +0.238] |
| Coupling set at −0.50 | day 11 | 1.411 [1.286, 1.622] | +0.643 [+0.576, +0.725] better | −0.399 [−0.430, −0.339] below | −0.067 [−0.091, −0.023] no difference | +0.973 [+0.909, +1.057] | +0.222 [+0.151, +0.331] |
| Coupling set at −0.50 | day 26 | 1.104 [0.777, 1.287] | +0.254 [+0.171, +0.415] better | −0.249 [−0.289, −0.131] below | +0.008 [−0.021, +0.066] no difference | +0.510 [+0.358, +0.712] | +0.290 [+0.162, +0.368] |
| Coupling set at −0.50 | day 70 | 0.058 [0.009, 0.165] | +0.003 [+0.000, +0.013] ahead, size open | −0.010 [−0.023, −0.000] below | −0.001 [−0.006, +0.000] no difference | +0.016 [+0.002, +0.040] | +0.015 [+0.003, +0.057] |
| Coupling set at −0.50 | without an event | 0.858 [0.717, 1.031] | +0.296 [+0.227, +0.405] better | −0.243 [−0.280, −0.163] below | −0.022 [−0.029, +0.017] no difference | +0.456 [+0.393, +0.619] | +0.209 [+0.135, +0.279] |
| Coupling set at −0.50 | with an event | 0.831 [0.631, 0.984] | +0.296 [+0.208, +0.358] better | −0.202 [−0.252, −0.149] below | −0.016 [−0.049, −0.008] no difference | +0.521 [+0.335, +0.567] | +0.171 [+0.100, +0.222] |
| Coupling set at −0.50 | 15 old bases | 1.002 [0.590, 1.051] | +0.361 [+0.288, +0.412] better | −0.182 [−0.267, −0.109] below | +0.000 [−0.027, +0.021] no difference | +0.603 [+0.390, +0.662] | +0.184 [+0.148, +0.289] |
| Coupling set at −0.50 | 10 new bases | 0.771 [0.655, 0.950] | +0.273 [+0.217, +0.344] better | −0.242 [−0.262, −0.160] below | −0.045 [−0.062, +0.013] no difference | +0.445 [+0.380, +0.541] | +0.204 [+0.127, +0.249] |
| Coupling set at −0.50 | KARST's simulator | 0.876 [0.655, 1.022] | +0.305 [+0.260, +0.384] better | −0.234 [−0.257, −0.163] below | −0.011 [−0.042, +0.012] no difference | +0.475 [+0.390, +0.648] | +0.189 [+0.123, +0.238] |
| Coupling set at −0.50 | alfak's simulator | 1.083 [no interval] | +0.338 [no interval] not read | −0.234 [no interval] not read | −0.015 [no interval] not read | +0.596 [no interval] | +0.248 [no interval] |
| Coupling set at −0.25 | all days | 1.091 [0.863, 1.149] | +0.322 [+0.286, +0.383] better | −0.248 [−0.296, −0.209] below | −0.005 [−0.034, +0.016] no difference | +0.557 [+0.485, +0.637] | +0.234 [+0.202, +0.320] |
| Coupling set at −0.25 | day 11 | 1.426 [1.232, 1.595] | +0.597 [+0.539, +0.671] better | −0.392 [−0.431, −0.341] below | −0.067 [−0.093, −0.028] no difference | +0.900 [+0.826, +1.009] | +0.262 [+0.195, +0.341] |
| Coupling set at −0.25 | day 26 | 1.356 [1.102, 1.441] | +0.359 [+0.232, +0.449] better | −0.265 [−0.324, −0.120] below | +0.019 [−0.001, +0.075] no difference | +0.647 [+0.478, +0.806] | +0.412 [+0.266, +0.540] |
| Coupling set at −0.25 | day 70 | 0.090 [0.023, 0.266] | +0.002 [+0.000, +0.013] ahead, size open | −0.022 [−0.076, −0.004] below | +0.000 [−0.004, +0.001] no difference | +0.029 [+0.004, +0.040] | +0.020 [+0.003, +0.101] |
| Coupling set at −0.25 | without an event | 1.102 [0.939, 1.227] | +0.385 [+0.315, +0.462] better | −0.279 [−0.326, −0.203] below | −0.004 [−0.042, +0.011] no difference | +0.644 [+0.522, +0.760] | +0.205 [+0.185, +0.283] |
| Coupling set at −0.25 | with an event | 0.740 [0.662, 1.034] | +0.230 [+0.198, +0.276] better | −0.196 [−0.254, −0.129] below | −0.036 [−0.062, −0.002] no difference | +0.395 [+0.309, +0.488] | +0.242 [+0.147, +0.309] |
| Coupling set at −0.25 | 15 old bases | 1.135 [0.835, 1.185] | +0.364 [+0.289, +0.412] better | −0.271 [−0.306, −0.146] below | −0.002 [−0.039, +0.017] no difference | +0.595 [+0.490, +0.644] | +0.251 [+0.202, +0.410] |
| Coupling set at −0.25 | 10 new bases | 0.911 [0.732, 1.101] | +0.272 [+0.240, +0.401] better | −0.239 [−0.296, −0.150] below | −0.009 [−0.059, +0.021] no difference | +0.467 [+0.388, +0.637] | +0.228 [+0.134, +0.299] |
| Coupling set at −0.25 | KARST's simulator | 0.964 [0.863, 1.149] | +0.322 [+0.286, +0.412] better | −0.248 [−0.292, −0.150] below | −0.002 [−0.030, +0.016] no difference | +0.513 [+0.485, +0.644] | +0.237 [+0.202, +0.324] |
| Coupling set at −0.25 | alfak's simulator | 1.078 [no interval] | +0.389 [no interval] not read | −0.234 [no interval] not read | −0.017 [no interval] not read | +0.582 [no interval] | +0.194 [no interval] |
| Coupling set at 0 | all days | 1.201 [1.076, 1.518] | +0.381 [+0.278, +0.486] better | −0.291 [−0.329, −0.222] below | −0.023 [−0.048, −0.000] no difference | +0.630 [+0.528, +0.745] | +0.342 [+0.268, +0.406] |
| Coupling set at 0 | day 11 | 1.418 [1.251, 1.674] | +0.633 [+0.431, +0.767] better | −0.410 [−0.468, −0.377] below | −0.067 [−0.138, −0.036] no difference | +0.931 [+0.698, +1.143] | +0.250 [+0.215, +0.359] |
| Coupling set at 0 | day 26 | 1.692 [1.407, 1.811] | +0.411 [+0.323, +0.520] better | −0.289 [−0.376, −0.191] below | +0.018 [−0.017, +0.098] no difference | +0.805 [+0.569, +0.895] | +0.555 [+0.465, +0.687] |
| Coupling set at 0 | day 70 | 0.375 [0.146, 1.444] | +0.024 [+0.004, +0.066] ahead, size open | −0.064 [−0.270, −0.045] below | −0.023 [−0.042, −0.000] behind, size open | +0.069 [+0.025, +0.294] | +0.165 [+0.070, +0.442] |
| Coupling set at 0 | without an event | 1.234 [1.103, 1.663] | +0.418 [+0.319, +0.454] better | −0.339 [−0.362, −0.236] below | −0.046 [−0.071, +0.020] no difference | +0.711 [+0.553, +0.807] | +0.319 [+0.244, +0.507] |
| Coupling set at 0 | with an event | 1.127 [0.926, 1.396] | +0.335 [+0.285, +0.461] better | −0.224 [−0.278, −0.189] below | −0.038 [−0.086, +0.020] no difference | +0.549 [+0.409, +0.745] | +0.277 [+0.165, +0.462] |
| Coupling set at 0 | 15 old bases | 1.284 [1.076, 1.916] | +0.393 [+0.228, +0.516] better | −0.291 [−0.329, −0.212] below | −0.010 [−0.042, +0.006] no difference | +0.692 [+0.448, +0.792] | +0.365 [+0.249, +0.671] |
| Coupling set at 0 | 10 new bases | 1.190 [0.856, 1.360] | +0.369 [+0.258, +0.521] better | −0.272 [−0.364, −0.201] below | −0.040 [−0.066, −0.004] no difference | +0.591 [+0.413, +0.840] | +0.305 [+0.180, +0.391] |
| Coupling set at 0 | KARST's simulator | 1.198 [1.106, 1.518] | +0.371 [+0.278, +0.467] better | −0.254 [−0.329, −0.222] below | −0.023 [−0.044, −0.000] no difference | +0.623 [+0.536, +0.745] | +0.353 [+0.268, +0.406] |
| Coupling set at 0 | alfak's simulator | 1.296 [no interval] | +0.409 [no interval] not read | −0.259 [no interval] not read | −0.054 [no interval] not read | +0.667 [no interval] | +0.329 [no interval] |
| Coupling set at +0.25 | all days | 1.476 [1.238, 1.629] | +0.432 [+0.298, +0.484] better | −0.280 [−0.333, −0.224] below | −0.063 [−0.112, +0.051] no difference | +0.691 [+0.490, +0.763] | +0.493 [+0.419, +0.622] |
| Coupling set at +0.25 | day 11 | 1.429 [1.201, 1.616] | +0.576 [+0.380, +0.822] better | −0.385 [−0.429, −0.260] below | −0.075 [−0.124, −0.032] no difference | +0.912 [+0.642, +1.082] | +0.278 [+0.250, +0.371] |
| Coupling set at +0.25 | day 26 | 1.710 [1.511, 1.949] | +0.540 [+0.372, +0.609] better | −0.296 [−0.374, −0.128] below | +0.026 [−0.047, +0.134] no difference | +0.829 [+0.680, +1.004] | +0.612 [+0.501, +0.813] |
| Coupling set at +0.25 | day 70 | 1.255 [0.724, 1.751] | +0.072 [+0.043, +0.127] ahead, size open | −0.177 [−0.327, −0.083] below | −0.060 [−0.107, +0.089] no difference | +0.216 [+0.136, +0.347] | +0.671 [+0.312, +0.825] |
| Coupling set at +0.25 | without an event | 1.357 [1.201, 1.713] | +0.388 [+0.194, +0.558] better | −0.314 [−0.378, −0.249] below | −0.084 [−0.150, −0.033] behind, size open | +0.611 [+0.487, +0.795] | +0.422 [+0.301, +0.526] |
| Coupling set at +0.25 | with an event | 1.254 [1.102, 1.599] | +0.384 [+0.202, +0.511] better | −0.249 [−0.287, −0.186] below | −0.037 [−0.063, +0.100] no difference | +0.592 [+0.409, +0.746] | +0.505 [+0.359, +0.650] |
| Coupling set at +0.25 | 15 old bases | 1.476 [1.238, 1.721] | +0.390 [+0.167, +0.479] better | −0.257 [−0.333, −0.175] below | −0.019 [−0.113, +0.161] not decided | +0.633 [+0.327, +0.789] | +0.622 [+0.466, +1.155] |
| Coupling set at +0.25 | 10 new bases | 1.398 [1.155, 1.644] | +0.456 [+0.298, +0.559] better | −0.301 [−0.433, −0.227] below | −0.077 [−0.126, +0.008] no difference | +0.726 [+0.490, +0.952] | +0.434 [+0.357, +0.493] |
| Coupling set at +0.25 | KARST's simulator | 1.484 [1.191, 1.629] | +0.390 [+0.248, +0.482] better | −0.239 [−0.333, −0.200] below | −0.049 [−0.103, +0.029] no difference | +0.703 [+0.411, +0.763] | +0.493 [+0.419, +0.722] |
| Coupling set at +0.25 | alfak's simulator | 1.108 [no interval] | +0.400 [no interval] not read | −0.306 [no interval] not read | −0.030 [no interval] not read | +0.634 [no interval] | +0.402 [no interval] |

