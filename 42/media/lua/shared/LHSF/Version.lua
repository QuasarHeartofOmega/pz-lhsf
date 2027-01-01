-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Single source of truth for version/protocol. 42/VERSION.txt must match VERSION.
LHSF = LHSF or {}

LHSF.Version = {
    VERSION = "0.1.0-alpha",
    PROTOCOL_VERSION = 1,
    PROTOCOL = 1, -- legacy alias of PROTOCOL_VERSION; transport still reads PROTOCOL
    ALIFE_EXPECTED = "1.5.6",
    NET_MODULE = "LHSF",
}

return LHSF.Version