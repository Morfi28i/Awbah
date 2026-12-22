"""quran-transcript >= 0.7 moved the tajweed tags from MappingPos.tajweed_rules to
PhonetizerMappings.ph_to_taj_rule_metas (pivot span + rule type). imam.py still reads the old
field, so with any published release it finds no madd and no qalqalah at all. This puts the new
tags back in the old shape: extra items that only the `for m in mp` loop sees."""
from types import SimpleNamespace
import imam
from quran_transcript.phonetics.tajweed_rulses import TajweedRuleType as T

NAMES = {T.NORMAL_MADD: 'NormalMaddRule', T.ELEWAD_MADD: 'NormalMaddRule', T.MONFASEL_MADD: 'MonfaselMaddRule',
         T.MOTTASEL_MADD: 'MottaselMaddRule', T.LAZIM_MADD: 'LazemMaddRule', T.AARED_MADD: 'AaredMaddRule',
         T.LEEN_MADD: 'LeenMaddRule', T.QALQALAH: 'Qalqalah'}
_cls = {n: type(n, (), {}) for n in set(NAMES.values()) | {'MottaselMaddPauseRule'}}


class _Mappings(list):
    def __init__(self, items, extra):
        super().__init__(items)
        self.extra = extra

    def __iter__(self):
        yield from list.__iter__(self)
        yield from self.extra


_orig = imam.quran_phonetizer


def phonetizer(text, moshaf, **kw):
    o = _orig(text, moshaf, **kw)
    ph, extra = o.phonemes, []
    for metas in o.mappings.ph_to_taj_rule_metas:
        for m in metas:
            name = NAMES.get(m.rule_type)
            if not name or m.pivot[0] < 0:
                continue
            # a muttasil whose hamza ends the recitation is read at a stop
            if name == 'MottaselMaddRule' and m.deps and m.deps[0][1] >= len(ph):
                name = 'MottaselMaddPauseRule'
            extra.append(SimpleNamespace(pos=tuple(m.pivot), deleted=False, tajweed_rules=[_cls[name]()]))
    for x in o.mappings:
        x.tajweed_rules = []  # only the translated tags count
    return SimpleNamespace(phonemes=ph, sifat=o.sifat, mappings=_Mappings(list(o.mappings), extra))


imam.quran_phonetizer = phonetizer
