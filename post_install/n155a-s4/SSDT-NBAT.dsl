DefinitionBlock ("", "SSDT", 2, "N155A", "BATUNIT", 1)
{
    External (\_SB.PCI0.SBRG.H_EC.ADP1, DeviceObj)
    External (\_SB.PCI0.SBRG.H_EC.BAT0, DeviceObj)
    External (\_SB.PCI0.SBRG.H_EC.ADP1.XPSR, MethodObj)
    External (\_SB.PCI0.SBRG.H_EC.BAT0.XBIF, MethodObj)
    External (\_SB.PCI0.SBRG.H_EC.BAT0.XBST, MethodObj)
    External (\_SB.PCI0.SBRG.H_EC.ECWR, FieldUnitObj)
    External (\_SB.PCI0.SBRG.H_EC.B1DC, FieldUnitObj)
    External (\_SB.PCI0.SBRG.H_EC.B1FV, FieldUnitObj)
    External (\_SB.PCI0.SBRG.H_EC.B1ST, FieldUnitObj)
    External (\_SB.PCI0.SBRG.H_EC.B1CR, FieldUnitObj)
    External (\_SB.PCI0.SBRG.H_EC.B1VT, FieldUnitObj)
    External (\_SB.PCI0.SBRG.H_EC.BPCN, FieldUnitObj)
    Scope (\_SB.PCI0.SBRG.H_EC.ADP1)
    {
        Method (_PSR, 0, Serialized)
        {
            If (!_OSI ("Darwin")) { Return (XPSR ()) }
            Return (\_SB.PCI0.SBRG.H_EC.ECWR & One)
        }
    }
    Scope (\_SB.PCI0.SBRG.H_EC.BAT0)
    {
        Method (_BIF, 0, Serialized)
        {
            If (!_OSI ("Darwin")) { Return (XBIF ()) }
            Local0 = XBIF ()
            Local1 = \_SB.PCI0.SBRG.H_EC.B1DC
            Local0 [Zero] = One
            Local0 [One] = Local1
            Local0 [2] = Local1
            Local0 [4] = \_SB.PCI0.SBRG.H_EC.B1FV
            Local0 [5] = Local1 / 10
            Local0 [6] = Local1 / 25
            Local0 [7] = Local1 / 100
            Local0 [8] = One
            Return (Local0)
        }
        Method (_BST, 0, Serialized)
        {
            If (!_OSI ("Darwin")) { Return (XBST ()) }
            Local0 = Package (4) { 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF }
            Local0 [Zero] = \_SB.PCI0.SBRG.H_EC.B1ST & 7
            Local0 [One] = \_SB.PCI0.SBRG.H_EC.B1CR
            Local1 = \_SB.PCI0.SBRG.H_EC.BPCN
            If (Local1 <= 100) { Local0 [2] = (\_SB.PCI0.SBRG.H_EC.B1DC * Local1) / 100 }
            Local0 [3] = \_SB.PCI0.SBRG.H_EC.B1VT
            Return (Local0)
        }
    }
}
