"""Write the report pages into a .pbix downloaded from the Power BI service.

Usage: python src/build_powerbi_report.py <downloaded.pbix> <output.pbix>

The downloaded file holds the data model. This script replaces its pages and keeps everything else.
"""
import json
import sys
import zipfile

SCHEMA = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition"
BLUE, ORANGE, NAVY, GREY = "#257de0", "#f47230", "#12263a", "#5b6b7c"   # orange marks problems
WIDTH, HEIGHT = 1280, 720


def text(value):
    return {"expr": {"Literal": {"Value": "'" + value.replace("'", "''") + "'"}}}


def literal(value):
    return {"expr": {"Literal": {"Value": value}}}


def colour(value):
    return {"solid": {"color": text(value)}}


def field(name, source=None):
    """'table.column' is a column. A name without a dot is a measure in fact_order."""
    table, _, column = name.partition(".")
    kind, table, column = ("Column", table, column) if column else ("Measure", "fact_order", name)
    return {kind: {"Expression": {"SourceRef": source or {"Entity": table}}, "Property": column}}


def projection(name, label=None):
    table, _, column = name.partition(".")
    item = {"field": field(name), "queryRef": name if column else f"fact_order.{name}", "nativeQueryRef": column or name}
    if label:
        item["displayName"] = label
    return item


def top_filter(category, measure, count):
    table = category.split(".")[0]
    sources = [{"Name": "t", "Entity": table, "Type": 0}]
    if table != "fact_order":
        sources.append({"Name": "f", "Entity": "fact_order", "Type": 0})
    measure_source = {"Source": "t" if table == "fact_order" else "f"}
    column = field(category, {"Source": "t"})
    query = {"Version": 2, "From": sources, "Select": [{**column, "Name": "field"}],
             "OrderBy": [{"Direction": 2, "Expression": field(measure, measure_source)}], "Top": count}
    return {"name": "top", "field": field(category), "type": "TopN", "filter": {
        "Version": 2,
        "From": [{"Name": "subquery", "Expression": {"Subquery": {"Query": query}}, "Type": 2},
                 {"Name": "t", "Entity": table, "Type": 0}],
        "Where": [{"Condition": {"In": {"Expressions": [column], "Table": {"SourceRef": {"Source": "subquery"}}}}}]}}


def container(title=None, note=None, background="#ffffff", centred=False, padding=(6, 6, 10, 10)):
    """The frame around a visual. note is fixed text, or a measure name in [brackets] so it follows the filters."""
    frame = {"title": [{"properties": {"show": literal("false")}}],
             "subTitle": [{"properties": {"show": literal("false")}}],
             "background": [{"properties": {"show": literal("true" if background else "false"),
                                            "color": colour(background or "#ffffff"), "transparency": literal("0D")}}],
             "border": [{"properties": {"show": literal("false")}}],
             "dropShadow": [{"properties": {"show": literal("false")}}],
             "padding": [{"properties": {side: literal(f"{size}D") for side, size in
                                         zip(("top", "bottom", "left", "right"), padding)}}]}
    align = text("center" if centred else "left")
    if title:
        frame["title"] = [{"properties": {"show": literal("true"), "text": text(title), "alignment": align,
                                          "fontSize": literal("10D" if centred else "12D"),
                                          "bold": literal("false" if centred else "true"),
                                          "fontColor": colour(GREY if centred else NAVY)}}]
        frame["general"] = [{"properties": {"altText": text(title)}}]
    if note:
        words = {"expr": field(note[1:-1])} if note.startswith("[") else text(note)
        frame["subTitle"] = [{"properties": {"show": literal("true"), "text": words, "alignment": align,
                                             "fontSize": literal("10D"), "fontColor": colour(GREY)}}]
    return frame


def visual(kind, box, roles, frame, objects=None, sort=None, top=None):
    """roles: {role: [names]}. sort: (name, 'Ascending' or 'Descending'). top: (category, measure, count)."""
    x, y, width, height = box
    query = {"queryState": {role: {"projections": [projection(*(n if isinstance(n, tuple) else (n,))) for n in names]}
                            for role, names in roles.items()}}
    if sort:
        query["sortDefinition"] = {"sort": [{"field": field(sort[0]), "direction": sort[1]}]}
    body = {"position": {"x": x, "y": y, "width": width, "height": height},
            "visual": {"visualType": kind, "query": query, "objects": objects or {},
                       "visualContainerObjects": frame, "drillFilterOtherVisuals": True}}
    if top:
        body["filterConfig"] = {"filters": [top_filter(*top)]}
    return body


def header(title, question):
    def run(words, size, hue, weight):
        return {"textRuns": [{"value": words, "textStyle": {"fontSize": f"{size}pt", "color": hue, "fontWeight": weight}}]}
    return {"position": {"x": 0, "y": 0, "width": WIDTH, "height": 68},
            "visual": {"visualType": "textbox", "objects": {"general": [{"properties": {"paragraphs": [
                run(f"Olist  |  {title}", 18, "#ffffff", "bold"), run(question, 10, "#c9d6e4", "normal")]}}]},
                "visualContainerObjects": container(background=NAVY, padding=(8, 4, 16, 10)), "drillFilterOtherVisuals": True}}


def navigator():
    """Buttons for changing page."""
    def state(name, **properties):
        return {"properties": properties, "selector": {"id": name}}
    return {"position": {"x": 16, "y": 74, "width": 1248, "height": 28},
            "visual": {"visualType": "pageNavigator", "objects": {
                "fill": [{"properties": {"show": literal("true")}}, state("default", fillColor=colour("#ffffff"), transparency=literal("0D")),
                         state("hover", fillColor=colour("#dfe8f2")), state("selected", fillColor=colour(BLUE), transparency=literal("0D"))],
                "text": [state("default", fontColor=colour(NAVY), fontSize=literal("10D")),
                         state("selected", fontColor=colour("#ffffff"), fontSize=literal("10D"), bold=literal("true"))],
                "outline": [{"properties": {"show": literal("false")}}]},
                "visualContainerObjects": container(background=None, padding=(0, 0, 0, 0)), "drillFilterOtherVisuals": True}}


def cards(*items):
    """items: (measure, label, note measure, is it a problem?). The note sits under the number."""
    out, width = [], (1248 - 10 * (len(items) - 1)) / len(items)
    for index, (name, title, note, problem) in enumerate(items):
        x = 16 + index * (width + 10)
        out.append(visual("card", (x, 108, width, 86), {"Values": [name]}, container(title, centred=True, padding=(5, 28, 4, 4)), {
            "labels": [{"properties": {"fontSize": literal("20D"), "labelDisplayUnits": literal("1D"), "bold": literal("true"),
                                       "color": colour(ORANGE if problem else NAVY)}}],
            "categoryLabels": [{"properties": {"show": literal("false")}}]}))
        out.append(visual("card", (x, 167, width, 25), {"Values": [note]}, container(background=None, padding=(0, 0, 2, 2)), {
            "labels": [{"properties": {"fontSize": literal("9D"), "bold": literal("false"), "color": colour(GREY)}}],
            "categoryLabels": [{"properties": {"show": literal("false")}}]}))
    return out


def bars(box, category, measure, title, note, count=None, order="Descending", top_by=None, kind="barChart", hue=None):
    """The value labels replace the value axis. hue is a measure that returns the bar colour."""
    point = {"properties": {"defaultColor": colour(BLUE)}}
    points = [point]
    if hue:
        points.append({"properties": {"fill": {"solid": {"color": {"expr": field(hue)}}}},
                       "selector": {"data": [{"dataViewWildcard": {"matchingOption": 1}}]}})
    units = {"labelDisplayUnits": literal("0D"), "labelPrecision": literal("2L")} if measure == "Sales" else {
        "labelDisplayUnits": literal("1D")}
    return visual(kind, box, {"Category": [category], "Y": [measure]}, container(title, note), {
        "categoryAxis": [{"properties": {"showAxisTitle": literal("false"), "innerPadding": literal("30D"),
                                         "fontSize": literal("9D"), "axisType": text("Categorical")}}],
        "valueAxis": [{"properties": {"show": literal("false"), "start": literal("0D"), "gridlineShow": literal("false")}}],
        "labels": [{"properties": {"show": literal("true"), "fontSize": literal("9D"), **units}}],
        "dataPoint": points}, sort=(measure, order), top=(category, top_by or measure, count) if count else None)


def columns(box, category, measure, title, note, hue=None, by_value=False):
    body = bars(box, category, measure, title, note, kind="columnChart", hue=hue)
    if by_value:   # many narrow columns, so the labels must be short
        body["visual"]["objects"]["labels"][0]["properties"].update(fontSize=literal("8D"), labelPrecision=literal("0L"))
    else:
        body["visual"]["query"]["sortDefinition"] = {"sort": [{"field": field(category), "direction": "Ascending"}]}
    return body


def line(box, measures, title, note, colours=(BLUE, ORANGE)):
    return visual("lineChart", box, {"Category": ["dim_date.month_start"], "Y": measures}, container(title, note), {
        "categoryAxis": [{"properties": {"showAxisTitle": literal("false"), "fontSize": literal("9D")}}],
        "valueAxis": [{"properties": {"showAxisTitle": literal("false"), "start": literal("0D"), "fontSize": literal("9D")}}],
        "dataPoint": [{"properties": {"fill": colour(c)}, "selector": {"metadata": f"fact_order.{m}"}} for m, c in zip(measures, colours)],
        "legend": [{"properties": {"show": literal("true" if len(measures) > 1 else "false"), "position": text("Top")}}],
        "lineStyles": [{"properties": {"showMarker": literal("true"), "lineChartType": text("linear"), "strokeWidth": literal("2D")}}]},
        sort=("dim_date.month_start", "Ascending"))


def slicers():
    """The same filters on every page. syncGroup keeps the choices when you change page."""
    out = []
    for i, (name, title, mode) in enumerate([("dim_date.date", "Order date", "Between"), ("fact_order.state", "Customer state", "Dropdown"),
                                             ("dim_product.category", "Product category", "Dropdown")]):
        inputs = {"properties": {"fontColor": colour(NAVY), "background": colour("#ffffff"), "textSize": literal("9D")}}
        body = visual("slicer", (610 + i * 220, 2, 214, 64), {"Values": [name]}, container(background=None, padding=(4, 2, 4, 4)), {
            "data": [{"properties": {"mode": text(mode)}}], "items": [inputs], "date": [inputs],
            "header": [{"properties": {"show": literal("true"), "text": text(title), "textSize": literal("9D"),
                                       "fontColor": colour("#ffffff")}}]})
        body["visual"]["syncGroup"] = {"groupName": title, "fieldChanges": True, "filterChanges": True}
        out.append(body)
    return out


TOP, LOW, ROW = 202, 462, 250   # y positions of the two chart rows, and their height
L2, R2, HALF = 16, 645, 619
T3, THIRD = [16, 435, 854], 410
Q4, QUARTER = [16, 331, 645, 960], 304
BIG = "Only categories with 100+ orders"
ORANGE_REVIEW = "[Review average insight]"

PAGES = {
    "Overview": ("How is the business doing?", [
        *cards(("Sales", "Sales", "Sales note", False), ("Orders", "Orders", "Orders note", False),
               ("Average order value", "Average order value", "Order value note", False),
               ("Customers", "Customers", "Customers note", False), ("Late rate", "Late deliveries", "Late note", True),
               ("Average review", "Average review", "Review note", False)),
        line((L2, TOP, HALF, ROW), ["Sales"], "Sales by month", "[Sales insight]"),
        line((R2, TOP, HALF, ROW), ["Orders"], "Orders by month", "[Orders insight]"),
        bars((L2, LOW, HALF, ROW), "dim_product.category", "Sales", "Top 8 categories by sales", "[Category insight]", 8),
        bars((R2, LOW, HALF, ROW), "fact_order.status", "Order count", "Orders by status", "[Status insight]")]),
    "Customers": ("Who buys, where are they, and do they come back?", [
        *cards(("Customers", "Customers", "Customers note", False), ("Repeat customer rate", "Repeat customers", "Repeat note", True),
               ("Spend per customer", "Spend per customer", "Spend note", False),
               ("Average order value", "Average order value", "Order value note", False)),
        bars((T3[0], TOP, THIRD, 340), "fact_order.state", "Sales", "Top 10 states by sales", "[State insight]", 10),
        bars((T3[1], TOP, THIRD, 340), "fact_order.place", "Sales", "Top 10 cities by sales", "[City insight]", 10),
        bars((T3[2], TOP, THIRD, 340), "fact_order.state", "Customers", "Top 10 states by customers", "[State customers insight]", 10),
        visual("tableEx", (L2, 552, 1248, 160), {"Values": [
            ("dim_customer.customer_type", "Customer type"), "Customers", "Orders", "Sales", "Average order value",
            "Spend per customer", "Average review"]}, container("One-time and repeat customers", "[Repeat insight]"),
            {"total": [{"properties": {"totals": literal("false")}}]})]),
    "Products and sellers": ("What sells, and who sells it?", [
        *cards(("Sales", "Sales", "Sales note", False), ("Orders", "Orders", "Orders note", False),
               ("Average order value", "Average order value", "Order value note", False),
               ("Top 20% sellers share", "Sales from the top 20% of sellers", "Sellers note", False)),
        bars((T3[0], TOP, THIRD, ROW), "dim_product.category", "Sales", "Top 8 categories by sales", "[Category insight]", 8),
        bars((T3[1], TOP, THIRD, ROW), "dim_product.category", "Orders", "Top 8 categories by orders", "Orders with an item in the category", 8),
        bars((T3[2], TOP, THIRD, ROW), "dim_seller.seller", "Sales", "Top 8 sellers by sales", "[Sellers insight]", 8),
        bars((L2, LOW, HALF, ROW), "dim_product.category", "Average order value (100+ orders)", "Highest sales per order", BIG, 8),
        bars((R2, LOW, HALF, ROW), "dim_product.category", "Average order value (100+ orders)", "Lowest sales per order", BIG, 8,
             "Ascending", "Low order value order")]),
    "Delivery": ("Are orders on time, and where do delays happen?", [
        *cards(("Late rate", "Late deliveries", "Seller handover insight", True), ("Median delivery days", "Typical delivery days (median)", "Delivery days note", False),
               ("Promised days", "Average days promised", "Promised note", False),
               ("Delivered orders", "Delivered orders", "Delivered note", False)),
        line((L2, TOP, HALF, ROW), ["Late rate"], "Late deliveries by month", "[Late month insight]", (ORANGE,)),
        line((R2, TOP, HALF, ROW), ["Carrier days", "Seller days"], "Average days with the carrier and the seller", "[Carrier insight]", (BLUE, NAVY)),
        columns((L2, LOW, HALF, ROW), "fact_order.state", "Late rate (100+ orders)", "Late deliveries by state (100+ orders)",
                "[Above average insight]", "Late colour", by_value=True),
        bars((Q4[2], LOW, QUARTER, ROW), "dim_product.category", "Late rate (100+ orders)", "Most late: categories",
             "Top 8 with 100+ orders", 8, hue="Late colour"),
        bars((Q4[3], LOW, QUARTER, ROW), "dim_seller.seller", "Late rate (100+ orders)", "Most late: sellers",
             "Top 8 with 100+ orders", 8, hue="Late colour")]),
    "Reviews": ("Are customers happy, and what makes them unhappy?", [
        *cards(("Average review", "Average review", "Review note", False), ("Low review rate", "Low reviews (1 or 2 stars)", "Low review note", True),
               ("Reviews", "Reviews", "Reviews note", False), ("Late rate", "Late deliveries", "Late note", True)),
        columns((Q4[0], TOP, QUARTER, ROW), "fact_order.review_score", "Reviews", "Reviews by score", "[Score insight]"),
        columns((Q4[1], TOP, QUARTER, ROW), "fact_order.delay_group", "Delivered review (100+ orders)", "Average review by delay", "[Delay insight]", "Delay colour"),
        columns((Q4[2], TOP, QUARTER, ROW), "fact_order.seller_group", "On-time low review rate", "Low reviews by sellers", "On-time orders with 1 or 2 stars", "Low review colour"),
        columns((Q4[3], TOP, QUARTER, ROW), "fact_order.item_group", "On-time low review rate", "Low reviews by items", "On-time orders with 1 or 2 stars", "Low review colour"),
        bars((T3[0], LOW, THIRD, ROW), "dim_product.category", "Delivered review (100+ orders)", "Lowest-rated categories (100+ orders)",
             ORANGE_REVIEW, 8, "Ascending", "Low rating order", hue="Review colour"),
        bars((T3[1], LOW, THIRD, ROW), "dim_product.category", "Delivered review (100+ orders)", "Highest-rated categories (100+ orders)",
             ORANGE_REVIEW, 8, hue="Review colour"),
        bars((T3[2], LOW, THIRD, ROW), "dim_seller.seller", "Delivered review (100+ orders)", "Lowest-rated sellers (100+ orders)",
             ORANGE_REVIEW, 8, "Ascending", "Low rating order", hue="Review colour")]),
}


def build():
    files, names = {}, []
    for number, (title, (question, visuals)) in enumerate(PAGES.items(), 1):
        page = f"page{number}"
        names.append(page)
        folder = f"Report/definition/pages/{page}"
        files[f"{folder}/page.json"] = {"$schema": f"{SCHEMA}/page/2.2.0/schema.json", "name": page, "displayName": title,
                                        "displayOption": "FitToPage", "height": HEIGHT, "width": WIDTH,
                                        "objects": {"background": [{"properties": {"color": colour("#eef2f6"), "transparency": literal("0D")}}]}}
        for index, body in enumerate([header(title, question), navigator(), *slicers(), *visuals]):
            name = f"{page}_visual{index:02d}"
            body["position"].update(z=index * 100, tabOrder=index * 100)
            files[f"{folder}/visuals/{name}/visual.json"] = {"$schema": f"{SCHEMA}/visualContainer/2.17.0/schema.json", "name": name, **body}
    files["Report/definition/pages/pages.json"] = {"$schema": f"{SCHEMA}/pagesMetadata/1.1.0/schema.json",
                                                   "pageOrder": names, "activePageName": names[0]}
    return files


def main(source, output):
    with zipfile.ZipFile(source) as old, zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as new:
        for item in old.infolist():
            if not item.filename.startswith("Report/definition/pages/"):
                new.writestr(item, old.read(item.filename), compress_type=item.compress_type)
        for name, body in build().items():
            new.writestr(name, json.dumps(body, ensure_ascii=False))
    print(f"Wrote {len(PAGES)} pages to {output}")


if __name__ == "__main__":
    main(*sys.argv[1:3])
