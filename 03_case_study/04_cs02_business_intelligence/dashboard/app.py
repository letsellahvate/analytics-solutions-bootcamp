"""Olist marketplace dashboard. Run: streamlit run dashboard/app.py"""
from pathlib import Path

import duckdb
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import streamlit as st

DATABASE = Path(__file__).resolve().parent.parent / "olist.duckdb"
BLUE, ORANGE, AQUA = "#257de0", "#f47230", "#00b894"

st.set_page_config(page_title="Olist marketplace dashboard", layout="wide")

if not DATABASE.exists():
    st.error("No data yet. Run `python src/build_model.py` first.")
    st.stop()


@st.cache_data
def load():
    with duckdb.connect(str(DATABASE), read_only=True) as con:
        orders = con.sql("""
            SELECT o.* EXCLUDE (sales, freight), o.sales::DOUBLE AS sales, o.freight::DOUBLE AS freight,
                   c.customer_type,
                   date_diff('hour', purchased_at, shipped_at) / 24.0 AS seller_days,
                   date_diff('hour', shipped_at, delivered_at) / 24.0 AS carrier_days
            FROM fact_order o JOIN dim_customer c USING (customer_unique_id)
        """).df()
        items = con.sql("""
            SELECT i.order_id, i.product_id, left(i.seller_id, 8) AS seller, i.price::DOUBLE AS price,
                   p.category
            FROM fact_order_item i JOIN dim_product p USING (product_id)
        """).df()
    orders["order_month"] = pd.to_datetime(orders["order_month"])
    orders["is_late"] = orders["is_late"].astype("float")
    orders["low_score"] = (orders["review_score"] <= 2).astype("float").where(orders["review_score"].notna())
    items["category"] = items["category"].str.replace("_", " ").str.capitalize()
    return orders, items


def show(fig, percent=None, money=None, height=340):
    """Apply the shared chart style. percent / money name the axis to format."""
    fig.update_layout(height=height, margin=dict(l=10, r=20, t=50, b=10), plot_bgcolor="white",
                      legend=dict(title=None, orientation="h", y=1.08, x=1, xanchor="right"),
                      bargap=0.25, title_font_size=16)
    fig.update_xaxes(gridcolor="#ececec", zeroline=False)
    fig.update_yaxes(gridcolor="#ececec", zeroline=False)
    if percent:
        fig.update_layout({f"{percent}axis_tickformat": ".0%"})
    if money:
        fig.update_layout({f"{money}axis_tickprefix": "R$ "})
    st.plotly_chart(fig, width="stretch")


def bars(data, x, y, title, label, **kwargs):
    """Horizontal bars, longest at the top."""
    fig = px.bar(data, x=x, y=y, orientation="h", title=title, labels={x: label, y: ""},
                 color_discrete_sequence=[BLUE])
    fig.update_yaxes(autorange="reversed", type="category")
    show(fig, **kwargs)


orders_all, items_all = load()

# ---------- Filters ----------
st.sidebar.header("Filters")
months = list(pd.date_range("2017-01-01", "2018-08-01", freq="MS"))
start, end = st.sidebar.select_slider("Order month", options=months, value=(months[0], months[-1]),
                                      format_func=lambda m: m.strftime("%b %Y"))
states = st.sidebar.multiselect("Customer state", sorted(orders_all["state"].unique()), placeholder="All states")
categories = st.sidebar.multiselect("Product category", sorted(items_all["category"].unique()),
                                    placeholder="All categories")
min_orders = st.sidebar.slider("Minimum orders in rankings", 20, 500, 100, step=10,
                               help="Hides small groups, where one bad order changes the average a lot.")
st.sidebar.caption("Months outside Jan 2017 to Aug 2018 are left out because they are incomplete.")

orders = orders_all[orders_all["order_month"].between(start, end)]
if states:
    orders = orders[orders["state"].isin(states)]
items = items_all
if categories:
    items = items[items["category"].isin(categories)]
    orders = orders[orders["order_id"].isin(items["order_id"])]
    # Count only the chosen categories' sales, not the rest of the order.
    orders = orders.assign(sales=orders["order_id"].map(items.groupby("order_id")["price"].sum()))

sales = orders[orders["is_sale"]]
delivered = orders[orders["is_delivered"]]
if sales.empty or delivered.empty:
    st.warning("No orders match these filters.")
    st.stop()

sale_items = items.merge(sales[["order_id"]], on="order_id")
# One row per order and group, so an order with three items isn't counted three times.
by_category = items[["order_id", "category"]].drop_duplicates().merge(delivered, on="order_id")
by_seller = items[["order_id", "seller"]].drop_duplicates().merge(delivered, on="order_id")


def rank(data, group):
    table = data.groupby(group).agg(orders=("order_id", "nunique"), late=("is_late", "mean"),
                                    review=("review_score", "mean")).reset_index()
    return table[table["orders"] >= min_orders]


# ---------- Header ----------
st.title("Olist marketplace dashboard")
st.caption(f"{start:%b %Y} to {end:%b %Y}. Sales are product prices in Brazilian reais, without freight. "
           "Canceled and unavailable orders are not counted as sales.")

kpis = st.columns(6)
customers = sales.groupby("customer_unique_id")["customer_type"].first()
total = sales["sales"].sum()
kpis[0].metric("Sales (R$)", f"{total / 1e6:,.1f}M" if total >= 1e6 else f"{total / 1e3:,.0f}K")
kpis[1].metric("Orders", f"{len(sales):,}")
kpis[2].metric("Average order value", f"R$ {sales['sales'].mean():,.0f}")
kpis[3].metric("Customers", f"{len(customers):,}")
kpis[4].metric("Late deliveries", f"{delivered['is_late'].mean():.1%}",
               help="Delivered after the estimated date, as a share of delivered orders.")
kpis[5].metric("Average review", f"{sales['review_score'].mean():.2f} / 5")

overview, customer, product, delivery, review = st.tabs(
    ["Overview", "Customers", "Products and sellers", "Delivery", "Reviews"])

# ---------- Overview ----------
with overview:
    monthly = sales.groupby("order_month").agg(sales=("sales", "sum"), orders=("order_id", "count")).reset_index()
    left, right = st.columns(2)
    with left:
        fig = px.line(monthly, x="order_month", y="sales", markers=True, title="Sales by month",
                      labels={"order_month": "", "sales": "Sales"}, color_discrete_sequence=[BLUE])
        fig.update_yaxes(rangemode="tozero")
        show(fig, money="y")
    with right:
        fig = px.line(monthly, x="order_month", y="orders", markers=True, title="Orders by month",
                      labels={"order_month": "", "orders": "Orders"}, color_discrete_sequence=[BLUE])
        fig.update_yaxes(rangemode="tozero")
        show(fig)
    best, worst = monthly.loc[monthly["sales"].idxmax()], monthly.loc[monthly["sales"].idxmin()]
    st.info(f"Highest month: **{best['order_month']:%b %Y}** (R$ {best['sales']:,.0f}). "
            f"Lowest month: **{worst['order_month']:%b %Y}** (R$ {worst['sales']:,.0f}).")
    st.subheader("Order status")
    status = orders["status"].value_counts().rename("Orders").to_frame()
    status["Share"] = (status["Orders"] / len(orders) * 100)
    status.index = status.index.str.capitalize().rename("Status")
    st.dataframe(status, column_config={
        "Orders": st.column_config.NumberColumn(format="localized"),
        "Share": st.column_config.NumberColumn(format="%.1f%%")})

# ---------- Customers ----------
with customer:
    by_state = sales.groupby("state").agg(customers=("customer_unique_id", "nunique"), orders=("order_id", "count"),
                                          sales=("sales", "sum"), aov=("sales", "mean")).reset_index()
    by_city = sales.assign(place=sales["city"].str.title() + ", " + sales["state"]).groupby("place").agg(
        customers=("customer_unique_id", "nunique"), orders=("order_id", "count"), sales=("sales", "sum")).reset_index()
    measure = st.radio("Rank places by", ["Sales", "Orders", "Customers"], horizontal=True).lower()
    money = "x" if measure == "sales" else None
    left, right = st.columns(2)
    with left:
        bars(by_state.nlargest(10, measure), measure, "state", f"Top 10 states by {measure}", measure.capitalize(), money=money)
    with right:
        bars(by_city.nlargest(10, measure), measure, "place", f"Top 10 cities by {measure}", measure.capitalize(), money=money)

    st.subheader("One-time and repeat customers")
    types = sales.groupby("customer_type").agg(
        Customers=("customer_unique_id", "nunique"), Orders=("order_id", "count"), Sales=("sales", "sum"),
        aov=("sales", "mean"), review=("review_score", "mean"))
    types["spend"] = types["Sales"] / types["Customers"]
    repeat_share = (customers == "Repeat").mean()
    st.info(f"**{repeat_share:.1%}** of customers have bought more than once. "
            "Repeat status looks at all their orders, not only the months selected.")
    st.dataframe(types.rename_axis("Customer type"), column_config={
        "Customers": st.column_config.NumberColumn(format="localized"),
        "Orders": st.column_config.NumberColumn(format="localized"),
        "Sales": st.column_config.NumberColumn("Sales (R$)", format="%,.0f"),
        "aov": st.column_config.NumberColumn("Average order (R$)", format="%.0f"),
        "review": st.column_config.NumberColumn("Average review", format="%.2f"),
        "spend": st.column_config.NumberColumn("Spend per customer (R$)", format="%.0f")})

# ---------- Products and sellers ----------
with product:
    cats = sale_items.groupby("category").agg(sales=("price", "sum"), orders=("order_id", "nunique")).reset_index()
    cats["aov"] = cats["sales"] / cats["orders"]
    left, right = st.columns(2)
    with left:
        bars(cats.nlargest(10, "sales"), "sales", "category", "Top 10 categories by sales", "Sales", money="x")
    with right:
        bars(cats.nlargest(10, "orders"), "orders", "category", "Top 10 categories by orders", "Orders")
    ranked = cats[cats["orders"] >= min_orders]
    left, right = st.columns(2)
    with left:
        bars(ranked.nlargest(7, "aov"), "aov", "category", "Highest sales per order", "Sales per order", money="x")
    with right:
        bars(ranked.nsmallest(7, "aov"), "aov", "category", "Lowest sales per order", "Sales per order", money="x")

    left, right = st.columns(2)
    sellers = sale_items.groupby("seller")["price"].sum().sort_values(ascending=False)
    with left:
        bars(sellers.head(10).reset_index(), "price", "seller", "Top 10 sellers by sales", "Sales", money="x")
    with right:
        fig = go.Figure()
        groups = [("Categories", cats["sales"], ORANGE, "dash"), ("Products", sale_items.groupby("product_id")["price"].sum(), AQUA, "dot"),
                  ("Sellers", sellers, BLUE, "solid")]
        for name, values, colour, dash in groups:
            values = values.sort_values(ascending=False)
            share = [0, *(values.cumsum() / values.sum())]
            rank_share = [i / len(values) for i in range(len(values) + 1)]
            step = max(1, len(share) // 300)
            fig.add_scatter(x=rank_share[::step] + [1], y=share[::step] + [1], name=name, mode="lines",
                            line=dict(color=colour, width=2, dash=dash),
                            hovertemplate="Top %{x:.0%} make %{y:.0%} of sales")
        fig.update_layout(title="How concentrated are sales?")
        fig.update_xaxes(title="Share of sellers, products or categories (biggest first)", tickformat=".0%")
        fig.update_yaxes(title="Share of sales")
        show(fig, percent="y")
    top = sellers.head(max(1, round(len(sellers) * 0.2))).sum() / sellers.sum()
    st.info(f"The top 20% of sellers make **{top:.0%}** of sales.")

# ---------- Delivery ----------
with delivery:
    columns = st.columns(3)
    columns[0].metric("Typical delivery time (median)", f"{delivered['delivery_days'].median():.0f} days")
    columns[1].metric("Average time promised", f"{delivered['estimated_days'].mean():.0f} days")
    late = delivered[delivered["is_late"] == 1]
    columns[2].metric("Typical delay when late (median)", f"{late['delay_days'].median():.0f} days" if len(late) else "None")

    monthly = delivered.groupby("order_month").agg(late=("is_late", "mean"), seller=("seller_days", "mean"),
                                                    carrier=("carrier_days", "mean")).reset_index()
    left, right = st.columns(2)
    with left:
        fig = px.line(monthly, x="order_month", y="late", markers=True, title="Late deliveries by month",
                      labels={"order_month": "", "late": "Late"}, color_discrete_sequence=[BLUE])
        fig.update_yaxes(rangemode="tozero")
        show(fig, percent="y")
    with right:
        fig = go.Figure()
        for column, name, colour in [("seller", "Seller (order to handover)", ORANGE), ("carrier", "Carrier (handover to door)", BLUE)]:
            fig.add_scatter(x=monthly["order_month"], y=monthly[column], name=name, mode="lines+markers", line_color=colour)
        fig.update_layout(title="Where the time goes")
        fig.update_yaxes(title="Average days", rangemode="tozero")
        show(fig)

    left, middle, right = st.columns(3)
    for column, data, group, title in [(left, delivered, "state", "Late rate: highest states"), (middle, by_category, "category", "Late rate: highest categories"),
                                       (right, by_seller, "seller", "Late rate: highest sellers")]:
        with column:
            bars(rank(data, group).nlargest(10, "late"), "late", group, title, "Late deliveries", percent="x")
    if late["seller_shipped_late"].notna().any():
        on_time = 1 - late["seller_shipped_late"].dropna().astype(float).mean()
        st.info(f"In **{on_time:.0%}** of late orders, the seller handed the parcel over on time. "
                "The delay happened after that, or the promised date was too short.")

# ---------- Reviews ----------
with review:
    left, right = st.columns(2)
    with left:
        scores = sales["review_score"].value_counts(normalize=True).sort_index().rename_axis("score").reset_index(name="share")
        fig = px.bar(scores, x="score", y="share", title="Review scores", text_auto=".0%",
                     labels={"score": "Score", "share": "Share of reviews"}, color_discrete_sequence=[BLUE])
        show(fig, percent="y")
    with right:
        labels = ["On time", "1–3 days late", "4–7 days late", "8+ days late"]
        bucket = pd.cut(delivered["delay_days"], [-1000, 0, 3, 7, 1000], labels=labels)
        scores = delivered.groupby(bucket, observed=True)["review_score"].mean().rename_axis("delay").reset_index(name="score")
        fig = px.bar(scores, x="delay", y="score", title="Average review by delay", text_auto=".1f",
                     labels={"delay": "", "score": "Average review"}, color_discrete_sequence=[BLUE])
        fig.update_yaxes(range=[0, 5])
        show(fig)

    st.subheader("What else goes with low reviews?")
    st.caption("Low means 1 or 2 stars. Late orders are left out here, so this shows other factors.")
    on_time = delivered[delivered["is_late"] == 0]
    factors = [
        ("Delivered in 7 days or less", on_time["delivery_days"] <= 7), ("Took more than 21 days", on_time["delivery_days"] > 21),
        ("One item", on_time["item_count"] == 1), ("Three or more items", on_time["item_count"] >= 3),
        ("One seller", on_time["seller_count"] == 1), ("More than one seller", on_time["seller_count"] > 1)]
    table = pd.DataFrame([{"Orders like this": name, "Orders": int(mask.sum()), "Low reviews": on_time.loc[mask, "low_score"].mean() * 100}
                          for name, mask in factors])
    st.dataframe(table, hide_index=True, column_config={
        "Orders": st.column_config.NumberColumn(format="localized"),
        "Low reviews": st.column_config.NumberColumn(format="%.1f%%")})

    for group, data, name in [("category", by_category, "categories"), ("seller", by_seller, "sellers")]:
        table = rank(data, group)
        left, right = st.columns(2)
        with left:
            bars(table.nsmallest(7, "review"), "review", group, f"Lowest-rated {name}", "Average review", height=300)
        with right:
            bars(table.nlargest(7, "review"), "review", group, f"Highest-rated {name}", "Average review", height=300)
