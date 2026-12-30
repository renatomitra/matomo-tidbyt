"""
Applet: Matomo Visitors
Summary: Website visitors per site
Description: Connect your Matomo and choose which websites to show. Each site gets its own screen with today's count, yesterday's count and a 7-day chart.
Author: Renato Mitra
"""

load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

# Animations are limited to 15 seconds: 5 sites x 3 seconds.
# With more sites, the app moves on to the next 5 every few minutes.
SITES_PER_CYCLE = 5
MS_PER_SITE = 3000
CYCLE_SECONDS = 300

STATS_TTL = 300
SITES_TTL = 3600
MAX_TOGGLES = 60
MAX_LABEL_LENGTH = 16

# Visits with a measurable duration. Matomo records 0 seconds for single-page
# visits, which is what most undetected bots produce.
BOT_FILTER = "visitDuration>0"

COLORS = ["#4FC3F7", "#FFB74D", "#81C784", "#F06292", "#BA68C8"]
WHITE = "#FFFFFF"
GREY = "#8A8A8A"
RED = "#FF6B6B"

METRICS = [
    schema.Option(display = "Visitors", value = "nb_uniq_visitors"),
    schema.Option(display = "Visits", value = "nb_visits"),
    schema.Option(display = "Actions", value = "nb_actions"),
]

DEMO = [
    {"label": "example.com", "values": [1120, 980, 1045, 1290, 1480, 1365, 1190]},
    {"label": "blog.example.com", "values": [20, 10, 9, 19, 38, 24, 17]},
]

def api_url(address):
    """Accepts 'matomo.example.com', a full URL or a copied dashboard link."""
    url = address.strip().split("?")[0].split("#")[0]
    url = url.removesuffix("index.php").rstrip("/")
    if "://" not in url:
        url = "https://" + url
    return url + "/index.php"

def matomo(address, token, method, params, ttl):
    """Calls the Matomo API and returns (data, error message)."""
    body = {
        "module": "API",
        "method": method,
        "format": "JSON",
        "token_auth": token.strip(),
    }
    body.update(params)

    # POST keeps the token out of URLs and server logs. Matomo 5 and newer
    # can also be set to reject tokens sent any other way.
    res = http.post(
        api_url(address),
        form_body = body,
        form_encoding = "application/x-www-form-urlencoded",
        ttl_seconds = ttl,
    )
    text = res.body().strip()
    if not (text.startswith("{") or text.startswith("[")):
        if res.status_code != 200:
            return None, "Matomo error: HTTP %d" % res.status_code
        return None, "No Matomo at this address"

    data = res.json()
    if type(data) == "dict" and data.get("result") == "error":
        message = str(data.get("message", ""))
        print("Matomo: " + message)
        if "token" in message.lower() or "authenticat" in message.lower():
            return None, "Matomo rejected the token"
        return None, "Matomo reported an error"
    if res.status_code != 200:
        return None, "Matomo error: HTTP %d" % res.status_code
    return data, None

def site_label(site):
    domain = site.get("main_url", "").split("://")[-1].split("/")[0].removeprefix("www.")
    name = site.get("name", "")
    if domain and len(domain) <= MAX_LABEL_LENGTH:
        return domain
    return (name or domain)[:MAX_LABEL_LENGTH]

def get_sites(address, token):
    """Returns (list of {id, name, label}, error message)."""
    data, error = matomo(address, token, "SitesManager.getSitesWithAtLeastViewAccess", {}, SITES_TTL)
    if error:
        return [], error
    if type(data) != "list":
        return [], "Unexpected Matomo reply"
    return [
        {"id": str(int(s["idsite"])), "name": s.get("name", ""), "label": site_label(s)}
        for s in data
    ], None

def day_value(day, metric):
    # Matomo returns an empty list for days without visits.
    if type(day) != "dict":
        return 0
    return int(day.get(metric, day.get("nb_visits", 0)))

def get_stats(address, token, sites, metric, hide_bots):
    """Returns (list of {label, values}, error message). The last value is today."""
    params = {
        "idSite": ",".join([s["id"] for s in sites]),
        "period": "day",
        "date": "last7",
    }
    if hide_bots:
        params["segment"] = BOT_FILTER
    data, error = matomo(address, token, "VisitsSummary.get", params, STATS_TTL)
    if error:
        return [], error
    if type(data) != "dict":
        return [], "Unexpected Matomo reply"

    # With a single site, Matomo leaves out the level with the site IDs.
    if len(sites) == 1:
        data = {sites[0]["id"]: data}

    stats = []
    for s in sites:
        days = data.get(s["id"])
        if type(days) != "dict":
            days = {}
        values = [day_value(days[d], metric) for d in sorted(days.keys())]
        stats.append({
            "label": s["label"],
            "color": s["color"],
            "values": [0] * (7 - len(values)) + values,
        })
    return stats, None

def format_number(n):
    if n >= 100000:
        return "%dk" % (n // 1000)
    if n >= 1000:
        rest = str(n % 1000)
        return "%d,%s" % (n // 1000, "0" * (3 - len(rest)) + rest)
    return str(n)

def bar_chart(values, color):
    height = 22
    top = max(values + [1])
    bars = []
    for i, value in enumerate(values):
        today = i == len(values) - 1
        bars.append(render.Padding(
            pad = (0, 0, 0 if today else 1, 0),
            child = render.Box(
                width = 3,
                height = max(1, value * height // top),
                color = color if today else color + "66",
            ),
        ))
    return render.Row(cross_align = "end", children = bars)

def site_screen(label, color, values):
    return render.Padding(
        pad = (1, 1, 0, 0),
        child = render.Column(
            children = [
                render.Text(label, font = "tom-thumb", color = color),
                render.Box(
                    height = 25,
                    child = render.Row(
                        expanded = True,
                        main_align = "space_between",
                        cross_align = "end",
                        children = [
                            render.Column(
                                children = [
                                    render.Text(format_number(values[-1]), font = "6x13", color = WHITE),
                                    render.Text("Yesterday", font = "tom-thumb", color = GREY),
                                    render.Text(format_number(values[-2]), font = "tom-thumb", color = GREY),
                                ],
                            ),
                            bar_chart(values, color),
                        ],
                    ),
                ),
            ],
        ),
    )

def message_screen(message, color):
    return render.Root(
        child = render.Padding(
            pad = (1, 1, 1, 0),
            child = render.Column(
                children = [
                    render.Text("Matomo", font = "tb-8", color = WHITE),
                    render.WrappedText(message, font = "tom-thumb", color = color, width = 62),
                ],
            ),
        ),
    )

def show(stats):
    return render.Root(
        delay = MS_PER_SITE,
        show_full_animation = True,
        child = render.Animation(
            children = [site_screen(s["label"], s["color"], s["values"]) for s in stats],
        ),
    )

def main(config):
    address = config.str("url", "")
    token = config.str("token", "")
    if not address and not token:
        return show([
            {"label": d["label"], "color": COLORS[i], "values": d["values"]}
            for i, d in enumerate(DEMO)
        ])
    if not address:
        return message_screen("Add your Matomo address in the settings", GREY)
    if not token:
        return message_screen("Add your Matomo token in the settings", GREY)

    sites, error = get_sites(address, token)
    if error:
        return message_screen(error, RED)

    typed_ids = [i.strip() for i in config.str("site_ids", "").split(",")]
    chosen = [s for s in sites if config.bool("site_" + s["id"], False) or s["id"] in typed_ids]
    if not chosen:
        return message_screen("Choose at least one website in the settings", GREY)
    for i, s in enumerate(chosen):
        s["color"] = COLORS[i % len(COLORS)]

    cycles = (len(chosen) + SITES_PER_CYCLE - 1) // SITES_PER_CYCLE
    start = (time.now().unix // CYCLE_SECONDS) % cycles * SITES_PER_CYCLE
    stats, error = get_stats(
        address,
        token,
        chosen[start:start + SITES_PER_CYCLE],
        config.str("metric", METRICS[0].value),
        config.bool("hide_bots", False),
    )
    if error:
        return message_screen(error, RED)
    return show(stats)

def site_fields(token, config = None):
    """Creates one switch per website once Matomo is connected."""
    if not token:
        return []

    # Tidbyt only passes the token to this function, so the website list
    # can't be loaded there. Tronbyt also passes the rest of the settings.
    if config == None:
        return [
            schema.Text(
                id = "site_ids",
                name = "Website IDs",
                desc = "Matomo IDs of the websites to show, separated by commas, e.g. 1,3.",
                icon = "globe",
            ),
        ]

    address = config.get("url") or ""
    if not address:
        return []
    sites, error = get_sites(address, token)
    if error:
        return [
            schema.Toggle(
                id = "connection_error",
                name = "Connection failed",
                desc = error,
                icon = "triangleExclamation",
                default = False,
            ),
        ]
    return [
        schema.Toggle(
            id = "site_" + s["id"],
            name = s["name"] or s["label"],
            desc = "Show %s on the display." % s["label"],
            icon = "globe",
            default = False,
        )
        for s in sites[:MAX_TOGGLES]
    ]

def token_field():
    options = {
        "id": "token",
        "name": "Matomo token",
        "desc": "Create it in Matomo under Settings > Personal > Security. Use a user with view access only.",
        "icon": "key",
    }
    field = schema.Text(**options)

    # Tronbyt can mask secret fields, Tidbyt doesn't know this option.
    if hasattr(field, "secret"):
        field = schema.Text(secret = True, **options)
    return field

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "url",
                name = "Matomo address",
                desc = "For example https://matomo.example.com",
                icon = "link",
            ),
            token_field(),
            schema.Generated(
                id = "sites",
                source = "token",
                handler = site_fields,
            ),
            schema.Dropdown(
                id = "metric",
                name = "Metric",
                desc = "The number to show for each website.",
                icon = "chartSimple",
                default = METRICS[0].value,
                options = METRICS,
            ),
            schema.Toggle(
                id = "hide_bots",
                name = "Hide likely bots",
                desc = "Only count visits with a measurable duration. Also hides real people who view a single page.",
                icon = "robot",
                default = False,
            ),
        ],
    )
