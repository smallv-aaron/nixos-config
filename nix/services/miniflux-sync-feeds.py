"""Make Miniflux's subscriptions match miniflux-feeds.opml.

Run by miniflux-sync-feeds (miniflux.nix) as
    python3 miniflux-sync-feeds.py <opml> <api base url> <max age>
with ADMIN_USERNAME and ADMIN_PASSWORD in the environment. It

1. imports the OPML, which subscribes to the feeds not yet subscribed;
2. moves each feed to the category the OPML puts it in;
3. unsubscribes from feeds the OPML doesn't list, then deletes the
   categories this leaves empty (except "All", Miniflux's default);
4. sets the block rule that skips entries older than <max age>, so a newly
   added blog doesn't bring its whole archive;
5. marks unread entries older than <max age> as read.
"""

import base64
import json
import os
import sys
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET

opml_path, api, max_age = sys.argv[1:4]
auth = base64.b64encode(
    f"{os.environ['ADMIN_USERNAME']}:{os.environ['ADMIN_PASSWORD']}".encode()
).decode()


def call(method, path, body=None, content_type="application/json"):
    if body is not None and content_type == "application/json":
        body = json.dumps(body).encode()
    request = urllib.request.Request(
        api + path,
        data=body,
        method=method,
        headers={"Authorization": f"Basic {auth}", "Content-Type": content_type},
    )
    # Miniflux may still be starting up right after a switch.
    for attempt in range(10):
        try:
            with urllib.request.urlopen(request, timeout=60) as response:
                data = response.read()
                return json.loads(data) if data else None
        except urllib.error.HTTPError as error:
            sys.exit(f"{method} {path}: {error.code} {error.read().decode()}")
        except OSError:
            if attempt == 9:
                raise
            time.sleep(3)


def days(age):
    # The block rule takes durations like 30d; the entry filter takes a time.
    assert age.endswith("d"), age
    return int(age[:-1])


with open(opml_path, "rb") as f:
    opml = f.read()

# feed URL -> category title, as the OPML lists them
wanted = {}
for category in ET.fromstring(opml).find("body"):
    for feed in category:
        wanted[feed.get("xmlUrl")] = category.get("title") or category.get("text")

print(call("POST", "/v1/import", opml, "application/xml").get("message"))

categories = {c["title"]: c["id"] for c in call("GET", "/v1/categories")}
# The import only creates a category for a feed it adds, so a new category
# holding only moved feeds doesn't exist yet.
for title in set(wanted.values()) - categories.keys():
    print(f"Creating the category {title}")
    categories[title] = call("POST", "/v1/categories", {"title": title})["id"]

for feed in call("GET", "/v1/feeds"):
    url, title = feed["feed_url"], feed["title"]
    if url not in wanted:
        print(f"Unsubscribing from {title} ({url})")
        call("DELETE", f"/v1/feeds/{feed['id']}")
    elif feed["category"]["title"] != wanted[url]:
        print(f"Moving {title} to {wanted[url]}")
        call("PUT", f"/v1/feeds/{feed['id']}", {"category_id": categories[wanted[url]]})

keep = set(wanted.values()) | {"All"}
for category in call("GET", "/v1/categories?counts=true"):
    if category["title"] not in keep and category["feed_count"] == 0:
        print(f"Deleting the empty category {category['title']}")
        call("DELETE", f"/v1/categories/{category['id']}")

me = call("GET", "/v1/me")
rule = f"EntryDate=max-age:{max_age}"
if me["block_filter_entry_rules"] != rule:
    print(f"Setting the block rule {rule}")
    call("PUT", f"/v1/users/{me['id']}", {"block_filter_entry_rules": rule})

cutoff = int(time.time()) - days(max_age) * 86400
old = call("GET", f"/v1/entries/ids?status=unread&published_before={cutoff}")
if old["entry_ids"]:
    print(f"Marking {len(old['entry_ids'])} entries older than {max_age} as read")
    call("PUT", "/v1/entries", {"entry_ids": old["entry_ids"], "status": "read"})
