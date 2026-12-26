#!/usr/bin/env python3
"""Makes character pictures with PixAI, one at a time, and records every prompt.

Read "Making pictures with PixAI" in docs/ART_GUIDE.md first. It has the user's limits
on credits, which this script enforces.

  generate <character> <picture> --prompt-file FILE [--reference PICTURE:RUN ...]
  fetch    <character> <picture> --run N     Downloads a run again. Costs nothing.
  note     <character> <picture> --run N TEXT
  choose   <character> <picture> --run N     Puts a run in the game.
  icon     <character> <form> --box X,Y,SIZE  Cuts icon.png from her front picture. Costs nothing.
  render   <character>                       Rewrites the readable prompt list.

<character> is a folder in assets/characters, such as s3_hero. <picture> is a form and a
file name without .png, such as form_1/battle_front.
"""

import argparse
import datetime
import hashlib
import io
import json
import os
import pathlib
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
API = "https://api.pixai.art/v2"
MAX_RUNS = 10
MODELS = {
    "Tsubaki 3.5": "2084181602237314823",
    "Tsubaki 3.5 Flash": "2088487252071792482",
}


class PixaiError(Exception):
    pass


def request(method, path, body=None):
    # In a cloud session the key is added on the way out, so any value works here.
    key = os.environ.get("PIXAI_API_KEY", "placeholder")
    call = urllib.request.Request(
        API + path,
        method=method,
        data=None if body is None else json.dumps(body).encode(),
        headers={
            "Authorization": f"Bearer {key}",
            "Content-Type": "application/json",
            "User-Agent": "art-tool/1.0",
        },
    )
    with urllib.request.urlopen(call, timeout=60) as response:
        return json.load(response)


def download(url):
    # No key here: pictures are on another host, which must never receive it.
    call = urllib.request.Request(url, headers={"User-Agent": "art-tool/1.0"})
    with urllib.request.urlopen(call, timeout=120) as response:
        return response.read()


class Record:
    """Every run of every picture of one character."""

    def __init__(self, character, root=ROOT):
        if not re.fullmatch(r"[a-z0-9]+(_[a-z0-9]+)*", character):
            raise PixaiError(f"{character}: use the folder name, such as s3_hero")
        self.character = character
        self.root = root
        self.path = root / "docs" / "art_prompts" / f"{character}.json"
        self.pictures = json.loads(self.path.read_text("utf-8")) if self.path.exists() else {}

    def runs(self, picture):
        if not re.fullmatch(r"(civilian|form_[1-9][0-9]*)/[a-z0-9_]+", picture):
            raise PixaiError(f"{picture}: use a form and a file name, such as form_1/battle_front")
        return self.pictures.setdefault(picture, {"chosen_run": None, "sha256": None, "runs": []})["runs"]

    def run(self, picture, number):
        for run in self.runs(picture):
            if run["run"] == number:
                return run
        raise PixaiError(f"{picture} has no run {number}")

    def save(self):
        self.path.parent.mkdir(parents=True, exist_ok=True)
        self.path.write_text(json.dumps(self.pictures, ensure_ascii=False, indent=2) + "\n", "utf-8")
        self.path.with_suffix(".md").write_text(self.markdown(), "utf-8")

    def markdown(self):
        lines = [
            f"# Picture prompts: {self.character}",
            "",
            f"Written by `tools/art/pixai.py` from `{self.character}.json`. Do not edit it by hand. "
            "To make your own version on PixAI, copy the settings and the prompt of a run. "
            "The same seed gives a similar picture, and another seed gives a new one.",
        ]
        for picture, entry in self.pictures.items():
            lines += ["", f"## {picture}.png"]
            if entry.get("cut_from"):
                lines += ["", f"Cut from {entry['cut_from']}."]
            for run in entry["runs"]:
                chosen = " (in the game)" if run["run"] == entry["chosen_run"] else ""
                lines += [
                    "",
                    f"### Run {run['run']}{chosen}",
                    "",
                    f"- **Model:** {run['model']}, {run['mode'] or 'one fixed'} mode, prompt helper off",
                    f"- **Size:** {run['width']} x {run['height']}",
                    f"- **Seed:** {run['seed'] or 'unknown'}",
                    f"- **Reference pictures:** {', '.join(run['references']) or 'none'}",
                    f"- **Credits:** {run['credits'] if run['credits'] is not None else 'unknown'}",
                    f"- **Date:** {run['date']}",
                ]
                if run["note"]:
                    lines.append(f"- **Result:** {run['note']}")
                lines += ["", "Prompt:", "", "```", run["prompt"], "```"]
                if run["negative_prompt"]:
                    lines += ["", "Negative prompt:", "", "```", run["negative_prompt"], "```"]
        return "\n".join(lines) + "\n"


def generate(record, picture, prompt, negative="", model="Tsubaki 3.5", mode="pro",
             width=768, height=1280, seed=None, references=(), api=request):
    """Starts exactly one picture. Never repeats a request by itself, because each costs credits."""
    runs = record.runs(picture)
    if len(runs) >= MAX_RUNS:
        raise PixaiError(
            f"{picture} already has {MAX_RUNS} runs, which is the user's limit. Choose the best one."
        )
    if references and negative:
        raise PixaiError("PixAI does not accept a negative prompt together with reference pictures")
    media = []
    for reference in references:
        name, _, number = reference.rpartition(":")
        found = record.run(name, int(number))["media_id"]
        if not found:
            raise PixaiError(f"{reference} has no finished picture")
        media.append(found)
    body = {
        "modelVersionId": MODELS[model],
        "prompt": prompt,
        "width": width,
        "height": height,
        "batchSize": 1,
        "promptHelper": "disable",
    }
    if "Flash" in model:
        mode = ""
    else:
        body["mode"] = mode
    if negative:
        body["negativePrompt"] = negative
    if seed is not None:
        body["seed"] = seed
    if media:
        body["contextImages"] = media
    run = {
        "run": len(runs) + 1, "date": datetime.date.today().isoformat(), "model": model, "mode": mode,
        "width": width, "height": height, "seed": seed, "prompt": prompt, "negative_prompt": negative,
        "references": list(references), "task_id": None, "media_id": None, "credits": None, "note": "",
    }
    # Saved first, so that a lost connection still counts towards the limit.
    runs.append(run)
    record.save()
    try:
        run["task_id"] = api("POST", "/image/create", body)["id"]
    except urllib.error.HTTPError as error:
        if 400 <= error.code < 500:
            # PixAI refused it, so nothing was made or paid for.
            runs.remove(run)
            record.save()
        raise PixaiError(f"PixAI answered {error.code}: {error.read().decode(errors='replace')[:800]}")
    record.save()
    return run


def finish(record, run, folder, api=request, get=download, pause=3.0, limit=300.0):
    """Waits for a run and saves its picture. Safe to repeat."""
    if not run["task_id"]:
        raise PixaiError("This run never got an answer from PixAI. Look for it in PixAI's own history.")
    end = time.monotonic() + limit
    while True:
        task = api("GET", f"/task/{run['task_id']}")
        if task["status"] not in ("waiting", "running"):
            break
        if time.monotonic() > end:
            raise PixaiError("Still being made. Use fetch in a few minutes. Do not generate again.")
        time.sleep(pause)
    run["credits"] = task.get("paidQuota")
    if task["status"] != "completed":
        run["note"] = f"PixAI reported: {task['status']}"
        record.save()
        raise PixaiError(run["note"])
    outputs = task["outputs"]
    run["seed"] = outputs.get("seed") or run["seed"]
    run["media_id"] = outputs["mediaIds"][0]
    record.save()
    url = (outputs.get("mediaUrls") or [None])[0]
    if not url:
        media = api("GET", f"/media/batch?ids={run['media_id']}")[0]
        url = next(item["url"] for item in media["urls"] if item["variant"] == "PUBLIC")
    try:
        data = get(url)
    except urllib.error.URLError as error:
        host = urllib.parse.urlsplit(url).hostname
        raise PixaiError(
            f"The picture is made, but could not be downloaded from {host}: {error.reason}. "
            "Allow that host, then use fetch. Do not generate again."
        )
    folder.mkdir(parents=True, exist_ok=True)
    from PIL import Image
    path = folder / f"run_{run['run']:02}.png"
    Image.open(io.BytesIO(data)).convert("RGB").save(path)
    return path


def cut_out(path):
    """Removes the background, and crops to the figure with a small margin."""
    from PIL import Image
    from rembg import new_session, remove
    picture = remove(Image.open(path).convert("RGB"), session=new_session("isnet-anime"))
    # Clears the faint haze and hardens almost solid pixels, but keeps soft edges.
    alpha = picture.getchannel("A").point(lambda a: max(0, min(255, round((a - 20) * 255 / 215))))
    picture.putalpha(alpha)
    box = alpha.getbbox()
    if box is None:
        raise PixaiError("Nothing was left after removing the background")
    margin = 8
    return picture.crop((box[0] - margin, box[1] - margin, box[2] + margin, box[3] + margin))


def safe_target(record, picture, force=False):
    """Where a picture belongs in the game. Fails if the user has put their own there."""
    record.runs(picture)
    target = record.root / "assets" / "characters" / record.character / f"{picture}.png"
    if target.exists() and not force:
        if hashlib.sha256(target.read_bytes()).hexdigest() != record.pictures[picture]["sha256"]:
            raise PixaiError(f"{target} was changed or added by hand, probably by the user. Ask before replacing it.")
    return target


def make_icon(record, form, box, force=False):
    from PIL import Image
    x, y, side = box
    picture = f"{form}/icon"
    target = safe_target(record, picture, force)
    front = Image.open(target.with_name("battle_front.png"))
    front.crop((x, y, x + side, y + side)).resize((256, 256), Image.LANCZOS).save(target)
    entry = record.pictures[picture]
    entry["sha256"] = hashlib.sha256(target.read_bytes()).hexdigest()
    entry["cut_from"] = f"{form}/battle_front.png at {x},{y}, {side} pixels wide"
    record.save()
    return target


def choose(record, picture, number, source, make=cut_out, force=False):
    record.run(picture, number)
    entry = record.pictures[picture]
    target = safe_target(record, picture, force)
    needs_cutout = not picture.endswith(("/gacha", "/icon", "/cutin"))
    if needs_cutout:
        result = make(source)
    else:
        from PIL import Image
        result = Image.open(source)
    target.parent.mkdir(parents=True, exist_ok=True)
    result.save(target)
    entry["chosen_run"] = number
    entry["sha256"] = hashlib.sha256(target.read_bytes()).hexdigest()
    record.save()
    return target


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["generate", "fetch", "note", "choose", "icon", "render"])
    parser.add_argument("character")
    parser.add_argument("picture", nargs="?")
    parser.add_argument("text", nargs="?", default="")
    parser.add_argument("--run", type=int)
    parser.add_argument("--box", help="left edge, top edge and size in pixels, such as 222,75,330")
    parser.add_argument("--prompt-file", type=pathlib.Path)
    parser.add_argument("--negative", default="")
    parser.add_argument("--model", choices=list(MODELS), default="Tsubaki 3.5")
    parser.add_argument("--mode", choices=["pro", "ultra"], default="pro")
    parser.add_argument("--width", type=int, default=768)
    parser.add_argument("--height", type=int, default=1280)
    parser.add_argument("--seed", type=int)
    parser.add_argument("--reference", action="append", default=[], help="for example form_1/battle_front:2")
    parser.add_argument("--out", type=pathlib.Path, default=ROOT / "build" / "art")
    parser.add_argument("--force", action="store_true", help="replace a picture that was changed by hand")
    options = parser.parse_args()
    try:
        record = Record(options.character)
        if options.command == "render":
            record.save()
            return
        if not options.picture:
            parser.error("name the picture, such as form_1/battle_front")
        if options.command == "icon":
            if not options.box:
                parser.error("icon needs --box")
            print(make_icon(record, options.picture, tuple(map(int, options.box.split(","))), options.force))
            return
        folder = options.out / options.character / options.picture
        if options.command == "generate":
            if not options.prompt_file:
                parser.error("generate needs --prompt-file")
            run = generate(
                record, options.picture, options.prompt_file.read_text("utf-8").strip(), options.negative,
                options.model, options.mode, options.width, options.height, options.seed, options.reference,
            )
            print(finish(record, run, folder), "credits:", run["credits"])
            return
        if options.run is None:
            parser.error("name the run with --run")
        run = record.run(options.picture, options.run)
        if options.command == "fetch":
            print(finish(record, run, folder), "credits:", run["credits"])
        elif options.command == "note":
            run["note"] = options.text
            record.save()
        else:
            source = folder / f"run_{options.run:02}.png"
            if not source.exists():
                source = finish(record, run, folder)
            print(choose(record, options.picture, options.run, source, force=options.force))
    except PixaiError as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main()
