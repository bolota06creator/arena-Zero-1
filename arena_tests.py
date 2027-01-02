import unittest

class Fighter:
    def __init__(self):
        self.health = 100.0
        self.attack_cooldown = 0.0
        self.is_defending = False

    def get_attack_damage(self, attack_name):
        damages = {
            "punch_left": 7.0,
            "punch_right": 7.0,
            "kick_left": 9.0,
            "kick_right": 9.0,
            "punch_pair": 14.0,
            "kick_pair": 17.0,
            "special": 22.0,
            "grab": 16.0
        }
        return damages.get(attack_name, 5.0)

    def take_hit(self, amount):
        if self.is_defending:
            amount *= 0.2
        self.health = max(0.0, self.health - amount)

    def perform_attack(self, attack_name):
        if self.attack_cooldown > 0.0:
            return False

        self.attack_cooldown = (
            0.34 if attack_name.endswith("pair") else 0.25
        )
        return True


class ArenaTests(unittest.TestCase):

    def setUp(self):
        self.fighter = Fighter()

    def test_soco_causa_sete_de_dano(self):
        damage = self.fighter.get_attack_damage("punch_left")
        self.fighter.take_hit(damage)
        self.assertEqual(self.fighter.health, 93.0)

    def test_chute_causa_nove_de_dano(self):
        damage = self.fighter.get_attack_damage("kick_left")
        self.fighter.take_hit(damage)
        self.assertEqual(self.fighter.health, 91.0)

    def test_defesa_reduz_dano_em_oitenta_porcento(self):
        self.fighter.is_defending = True
        self.fighter.take_hit(10.0)
        self.assertEqual(self.fighter.health, 98.0)

    def test_vida_nao_fica_negativa(self):
        self.fighter.take_hit(150.0)
        self.assertEqual(self.fighter.health, 0.0)

    def test_cooldown_bloqueia_ataque(self):
        primeiro = self.fighter.perform_attack("punch_left")
        segundo = self.fighter.perform_attack("punch_right")

        self.assertTrue(primeiro)
        self.assertFalse(segundo)


if __name__ == "__main__":
    unittest.main(verbosity=2)
