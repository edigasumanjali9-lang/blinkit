from generate_data import build_dataset

data = build_dataset()
clusters = data["clusters"]
dark_stores = data["dark_stores"]
categories = data["categories"]
orders = data["orders"]

def day_part(hour):
    if 6 <= hour <= 10:
        return "Morning"
    elif 11 <= hour <= 15:
        return "Afternoon"
    elif 16 <= hour <= 20:
        return "Evening"
    else:
        return "Late night"

print("=== Task 1 ===")
for h in [6, 10, 11, 15, 16, 20, 21, 23]:
    print(h, "->", day_part(h))

mismatches = sum(1 for o in orders if o["day_part"] != day_part(o["order_hour"]))
print("Mismatches:", mismatches)

cluster_lookup = {c["cluster_id"]: (c["cluster_name"], c["city"]) for c in clusters}
store_lookup = {
    s["store_id"]: (s["store_name"], cluster_lookup[s["cluster_id"]][0], cluster_lookup[s["cluster_id"]][1])
    for s in dark_stores
}
category_lookup = {c["category_id"]: c["category_name"] for c in categories}

seen_stores = {o["store_id"] for o in orders}
print("\n=== Task 2 ===")
print("Total orders:", len(orders))
for s in dark_stores:
    if s["store_id"] not in seen_stores:
        print("Zero-order store:", s["store_id"], s["store_name"])

def segment_stats(rows):
    n = len(rows)
    if n == 0:
        return (0, 0.0, 0.0, 0.0, None)
    comp = sum(1 for r in rows if r["delivery_minutes"] <= 10) / n * 100.0
    mean = sum(r["delivery_minutes"] for r in rows) / n
    std = (sum((r["delivery_minutes"] - mean) * 2 for r in rows) / n) * 0.5
    freq = {}
    for r in rows:
        d = r["delivery_minutes"]
        freq[d] = freq.get(d, 0) + 1
    mode = max(freq.items(), key=lambda x: x[1])[0]
    return (n, round(comp, 2), round(mean, 2), round(std, 2), mode)

print("\n=== Task 3 ===")
print("All orders:", segment_stats(orders))
disagreements = sum(1 for o in orders if (1 if o["delivery_minutes"] <= 10 else 0) != o["within_10_min"])
print("Flag disagreements:", disagreements)

def show_group(title, get_key, keys):
    print("\n---", title, "---")
    for k in keys:
        rows = [o for o in orders if get_key(o) == k]
        print(k, "->", segment_stats(rows))

print("\n=== Task 4 ===")
show_group("By Hour", lambda o: o["order_hour"], sorted({o["order_hour"] for o in orders}))
show_group("By Cluster", lambda o: store_lookup[o["store_id"]][1], sorted({c["cluster_name"] for c in clusters}))
show_group("By Category", lambda o: category_lookup[o["category_id"]], sorted({c["category_name"] for c in categories}))
show_group("By Day Part", lambda o: o["day_part"], ["Morning", "Afternoon", "Evening", "Late night"])

print("\n=== Task 5 & 6 ===")
cells = {}
for c in sorted({c["cluster_name"] for c in clusters}):
    for dp in ["Morning", "Afternoon", "Evening", "Late night"]:
        rows = [o for o in orders if store_lookup[o["store_id"]][1] == c and o["day_part"] == dp]
        cells[(c, dp)] = rows
        print((c, dp), "->", segment_stats(rows))

qual = [(segment_stats(v)[1], k, v) for k, v in cells.items() if len(v) >= 100]
qual.sort(key=lambda x: x[0])
top3 = qual[:3]
print("\nBottom 3 (>=100 orders):")
for idx, (comp, k, v) in enumerate(top3, 1):
    late = sum(1 for r in v if r["delivery_minutes"] > 10)
    print(idx, k, "compliance:", comp, "late:", late)

all_pick = sum(o["pick_minutes"] for o in orders) / len(orders)
all_ride = sum(o["ride_minutes"] for o in orders) / len(orders)
print("\n=== Task 7 ===")
print("Overall pick/ride:", round(all_pick, 2), round(all_ride, 2))
for _, k, v in top3:
    p_mean = sum(r["pick_minutes"] for r in v) / len(v)
    r_mean = sum(r["ride_minutes"] for r in v) / len(v)
    print(k, "pick:", round(p_mean, 2), "ride:", round(r_mean, 2))
    for cat in sorted({c["category_name"] for c in categories}):
        c_rows = [r for r in v if category_lookup[r["category_id"]] == cat]
        if len(c_rows) >= 20:
            print(" ", cat, "->", segment_stats(c_rows))

b_keys = {k for _, k, _ in top3}
print("\n=== Task 8 ===")
for city in sorted({c["city"] for c in clusters}):
    w12_all = [o for o in orders if store_lookup[o["store_id"]][2] == city and o["order_week"] in (1, 2)]
    w78_all = [o for o in orders if store_lookup[o["store_id"]][2] == city and o["order_week"] in (7, 8)]
    w12_ex = [o for o in w12_all if (store_lookup[o["store_id"]][1], o["day_part"]) not in b_keys]
    w78_ex = [o for o in w78_all if (store_lookup[o["store_id"]][1], o["day_part"]) not in b_keys]
    print(city, "ALL W1-2:", segment_stats(w12_all)[1], "W7-8:", segment_stats(w78_all)[1],
          "| OUTSIDE W1-2:", segment_stats(w12_ex)[1], "W7-8:", segment_stats(w78_ex)[1])