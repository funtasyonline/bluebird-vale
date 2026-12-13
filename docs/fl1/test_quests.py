"""Offline coverage for quest walkthrough indexing."""

import unittest

from quests import quest_index


class QuestTests(unittest.TestCase):
    def test_story_uses_labels_and_innermost_table(self):
        page = {
            "id": "Quest_Pages/vale.php",
            "blocks": ["Vale", ["Lost Coin"], ["Rewards:", "2 fame"],
                       ["Requirment:", "Level 7"], "Find the coin.", ["See another page."]],
            "tables": [[1, 5], [1, 4], [5, 5]],
        }
        self.assertEqual(quest_index(page), [
            dict(name="Lost Coin", requirements="Level 7", rewards="2 fame", block=1, end_block=4),
        ])

    def test_class_quests_share_one_table(self):
        page = {
            "id": "Quest_Pages/skillquest.php",
            "blocks": [["Wind"], ["Requirement: Level 1 / Location: Hill"],
                       "Breeze", "Requirements: Wind", "Rewards: Song", "Details: On the hill.",
                       "Wind", "Requirement: Level 1", "Location: Hill"],
            "tables": [[0, 8]],
        }
        self.assertEqual(quest_index(page), [
            dict(name="Wind", requirements="Level 1", rewards="", block=0, end_block=1),
            dict(name="Breeze", requirements="Wind", rewards="Song", block=2, end_block=5),
        ])

    def test_summary_is_not_a_walkthrough(self):
        page = {
            "id": "Quest_Pages/fame.php",
            "blocks": [["Vale"], ["Quest name:", "Requirements:", "Rewards:"],
                       ["Lost Coin", "Level 7", "2 fame"]],
            "tables": [[0, 2]],
        }
        self.assertEqual(quest_index(page), [])
