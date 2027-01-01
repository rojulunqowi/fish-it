--!nonstrict
local Theme = {}
local function c(hex) return Color3.fromHex(hex) end
function Theme.get(name)
    return {
        bg=c("09090F"), sidebar=c("10101A"), card=c("171724"), primary=c(name=="Blue" and "4F8CFF" or "8B5CF6"),
        secondary=c("A78BFA"), accent=c("C084FC"), text=c("F5F3FF"), muted=c("9693A8"),
        success=c("22C55E"), warning=c("F59E0B"), error=c("EF4444"), border=c("29263A"),
    }
end
return Theme
