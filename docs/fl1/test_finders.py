"""Small offline fixtures for the two public results layouts."""

import unittest

from lxml.html import fromstring

from finders import parse_results

NPC = "Html_Pages/npc_finder.php?location_select=Vale&search=1"
PET = "Pet_Info_Pages/newpetinfo6.php?Elements=Wind&submit=Search&page=2"


class FinderTests(unittest.TestCase):
    def test_npc_count_and_empty_fields(self):
        markup = """
        <div class="count">1 NPC found</div><table>
        <tr><th>NPC Name</th><th>Map</th><th>Coordinations</th><th>Building</th><th>Floor</th></tr>
        <tr><td>Fox</td><td><a>Vale</a></td><td><button>2:19</button></td><td></td><td>1F</td></tr>
        </table>"""
        blocks, (npc,) = parse_results(NPC, fromstring(markup))
        self.assertEqual(npc["building"], "")
        self.assertEqual(blocks[npc["block"]], ["Fox", "Vale", "2:19", "", "1F"])
        with self.assertRaises(ValueError):
            parse_results(NPC, fromstring(markup.replace("1 NPC", "2 NPCs")))

    def test_pets_with_the_same_name_and_different_levels(self):
        def rows(level):
            return f"""
            <tr><th>Blue Bird (Fuse Only)<br>Species: Bird</th></tr>
            <tr><td></td>
            <td><span class="tooltip">Vale<span>Vale</span></span></td>
            <td><span class="tooltip"><a>Glide</a><span>Fly for a turn</span></span></td>
            <td><span class="tooltip">Wind<span>dex</span></span></td></tr>
            <tr><td>Nr. of slots</td><td>HP</td><td>Min level</td><td>Max level</td>
            <td>Str</td><td>Dex</td><td>Luck</td><td>Con</td><td>Charm</td><td>Int</td><td>Growth</td></tr>
            <tr><td>2</td><td></td><td>{level}</td><td>20</td>
            <td>6</td><td>7</td><td>5</td><td>4</td><td>5</td><td>3</td><td>Dex</td></tr>"""

        doc = fromstring(f"""
        <form></form><table><tr><td>&lt;&lt; Page 2 / 2</td></tr>
        <tr><th></th><th>Locations</th><th>Skills</th><th>Element</th></tr>
        {rows(13)}{rows(16)}
        <tr><td>Page 2 / 2</td></tr></table>""")
        blocks, (first, second) = parse_results(PET, doc)
        self.assertEqual(first["type"], "Fuse Only")
        self.assertEqual(first["element_note"], "dex")
        self.assertEqual(first["hp"], "")
        self.assertEqual(first["skills"], ["Glide"])
        self.assertEqual(second["min_level"], 16)
        self.assertIn("min level 16", blocks[second["block"]])
        self.assertEqual(blocks[2:], [["Glide", "Fly for a turn"]])
        with self.assertRaises(ValueError):
            parse_results(PET.replace("page=2", "page=1"), doc)

    def test_empty_results(self):
        for key, markup in [(NPC, '<div class="count">0 NPCs found</div>'),
                            (PET, '<form></form><b>No results found</b>')]:
            self.assertEqual(parse_results(key, fromstring(markup))[1], [])


if __name__ == "__main__":
    unittest.main()
