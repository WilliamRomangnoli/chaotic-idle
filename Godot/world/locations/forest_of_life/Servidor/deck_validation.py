"""Server-owned catalogue for the current 1v1 deck protocol."""
from collections import Counter
from tcg_damage import RULES
from card_catalog import CREATURES, GEAR_CARDS, MUGIC_CARDS, DATA

from attack_database import ATTACK_COSTS, CARDS
from location_maps import MAPS


def validate_deck(raw):
    if not isinstance(raw, dict) or type(raw.get('format')) is not int or raw['format'] != 1:
        raise ValueError('Formato de deck invalido.')
    name = raw.get('name')
    if not isinstance(name, str) or not name.strip() or len(name) > 100:
        raise ValueError('Nome de deck invalido.')
    attacks = raw.get('attacks')
    if not isinstance(attacks, list) or len(attacks) != DATA["deck_rules"]["1"][1] or any(type(x) is not int or x not in ATTACK_COSTS for x in attacks):
        raise ValueError('Selecione 10 ataques validos.')
    if any(n > CARDS[k].get("max_copies", 2) for k,n in Counter(attacks).items()):
        raise ValueError('Maximo de duas copias por ataque.')
    points = sum(ATTACK_COSTS[x] for x in attacks)
    if points > DATA["deck_rules"]["1"][4]:
        raise ValueError('Limite de 10 Build Points excedido.')
    cats = raw.get('categories')
    if not isinstance(cats, dict) or set(cats) != {'creature','battlegear','mugic'}:
        raise ValueError('Categorias invalidas.')
    for key, allowed in [('creature', CREATURES), ('battlegear', GEAR_CARDS), ('mugic', (-1,*MUGIC_CARDS))]:
        values = cats[key]
        if not isinstance(values,list) or len(values)!=1 or type(values[0]) is not int or values[0] not in allowed:
            raise ValueError('Carta invalida: '+key)
    mugic = cats['mugic'][0]
    tribe = RULES['creatures'][CREATURES[cats['creature'][0]]]['tribe']
    if mugic != -1 and MUGIC_CARDS[mugic][1] not in ('generic', tribe):
        raise ValueError('Mugic incompativel com a tribo.')
    locations = raw.get('locations')
    if not isinstance(locations, list) or len(locations) != DATA['deck_rules']['1'][3] or any(type(x) is not int or x not in MAPS for x in locations):
        raise ValueError('Selecione uma localizacao implementada.')
    return {'name':name.strip(),'format':1,'attacks':list(attacks),'categories':{k:list(v) for k,v in cats.items()},'locations':list(locations),'build_points':points}
