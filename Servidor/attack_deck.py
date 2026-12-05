"""Server-owned attack hand; one physical copy per list entry."""
import random

class AttackDeck:
    def __init__(self, cards, rng=None):
        self.rng = rng if rng is not None else random.Random()
        self.pile = list(cards)
        if len(self.pile) != 10:
            raise ValueError('Expected ten validated attacks')
        self.rng.shuffle(self.pile)
        self.hand = [self.pile.pop() for _ in range(3)]
        self.discard = []
        self.revision = 0

    def foresight(self):
        return list(reversed(self.pile[-3:]))

    def choose_foresight(self, index):
        if type(index) is not int or not 0 <= index < 3 or len(self.pile)<3:
            raise ValueError('Invalid foresight choice')
        options = [self.pile.pop() for _ in range(3)]
        chosen = options.pop(index)
        self.pile[0:0] = list(reversed(options))
        self.pile.append(chosen)

    def squeeze_options(self):
        return list(reversed(self.pile[-2:]))

    def choose_squeeze(self, index):
        if type(index) is not int or not 0 <= index < 2 or len(self.pile) < 2:
            raise ValueError("Invalid squeeze choice")
        options = [self.pile.pop(), self.pile.pop()]
        self.pile.insert(0, options[1-index])
        self.pile.append(options[index])

    def use(self, slot, recycle=True):
        if type(slot) is not int or not 0 <= slot < 3:
            raise ValueError('Invalid attack slot')
        used = self.hand[slot]
        self.discard.append(used)
        self.hand[slot] = self.pile.pop()
        if recycle and len(self.pile) <= 2:
            self.pile.extend(self.discard)
            self.discard.clear()
            self.rng.shuffle(self.pile)
        self.revision += 1
        return used

    def reshuffle(self):
        self.rng.shuffle(self.pile)
        self.revision += 1

    def state(self):
        return dict(hand=list(self.hand), draw_count=len(self.pile), discard=list(self.discard), revision=self.revision)
