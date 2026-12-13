"""Named fields for the work and skill tables. Keep the site's units and qualifiers."""


def flat(value):
    return value.replace(" / ", " ")


def work_index(page):
    if page["id"].endswith("/workskills.php"):
        return
    header = []
    for i, row in enumerate(page["blocks"]):
        if isinstance(row, str):
            # Shield Making has individual header cells outside the first tr.
            if row == "Item" or header:
                header.append(row)
        elif row[1:3] == ["Item", "Level"]:
            header = row[1:]
        elif len(row) >= 6 and row[1]:
            fields = [key.lower().rstrip(":").replace(" ", "_") for key in header]
            values = dict(zip(fields, row[1:], strict=True))
            yield dict(block=i, skill=page["title"], name=flat(values.pop("item")), **values)


def skill_index(page):
    section = group = ""
    header = []
    blocks = page["blocks"]
    for i, row in enumerate(blocks):
        if not isinstance(row, list):
            continue
        if page["id"].endswith("/temples.php"):
            if len(row) == 2:
                section = row[0]
            elif section and len(row) >= 4:
                name, description, _, level = row[-4:]
                yield dict(block=i, name=flat(name), section=section,
                           description=description, level=level)
        elif page["id"].endswith("/petskills.php"):
            if len(row) == 5 and row[1] != "Name":
                _, name, description, teacher, requirements = row
                yield dict(block=i, name=flat(name), section="Pet combat",
                           description=description, teacher=teacher, requirements=requirements)
        elif row[0] == "Skill Name" and "Rank" in row:
            section = "Diviner Skills"
        elif len(row) == 5 and section == "Diviner Skills":
            name, role, rank, _, description = row
            yield dict(block=i, name=flat(name), section=flat(role),
                       rank=rank, description=description)
        elif row[1:2] == ["Icon:"]:
            header = row
            heading = blocks[i - 1][0]
            if "Element Damage:" in heading:
                heading = blocks[i - 2][0]
            section = heading.split(" / ")[0].rstrip(":")
            group = ""
        elif len(row) == 1:
            group = row[0].split(" / ")[0].rstrip(":")
        elif header and len(row) == len(header):
            name, _, level, mana, condition, *effect, description = row
            yield dict(block=i, name=flat(name), section=section, group=group,
                       level_kind=flat(header[2]).rstrip(":"), level=level, mana=mana,
                       condition=condition, effects=" ".join(effect), description=description)
