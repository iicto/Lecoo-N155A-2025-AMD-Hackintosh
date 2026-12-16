DefinitionBlock ("", "SSDT", 2, "N155A", "LIDTEST", 2)
{
    External (\_SB.PCI0.SBRG.H_EC, DeviceObj)
    External (\_SB.PCI0.SBRG.H_EC.LID0, DeviceObj)
    External (\_SB.PCI0.SBRG.H_EC.LID0.XLID, MethodObj)
    External (\_SB.PCI0.SBRG.H_EC.LSTE, FieldUnitObj)
    External (\_SB.PCI0.SBRG.H_EC.LIDS, IntObj)
    External (\_SB.PCI0.SBRG.H_EC.ECMT, MutexObj)
    Scope (\_SB.PCI0.SBRG.H_EC)
    {
        Method (NLST, 0, Serialized)
        {
            If (Acquire (ECMT, 0x0100)) { Return (0xFF) }
            Local0 = (LSTE & One) | ((LIDS & One) << One)
            Release (ECMT)
            Return (Local0)
        }
    }
    Scope (\_SB.PCI0.SBRG.H_EC.LID0)
    {
        Method (_LID, 0, Serialized)
        {
            If (!_OSI ("Darwin")) { Return (XLID ()) }
            Return (One)
        }
    }
}
