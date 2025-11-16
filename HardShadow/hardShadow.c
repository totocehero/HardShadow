
#include <ntddk.h>
#include <ntstrsafe.h>

// Préfixe pour faciliter le filtrage dans DebugView
#define LOG_PREFIX "[HardShadow] "

__forceinline BOOLEAN IsPdfProcess(PCUNICODE_STRING ImageFileName)
{
    DbgPrint(LOG_PREFIX "IsPdfProcess: ENTREE\n");

    if (!ImageFileName) {
        DbgPrint(LOG_PREFIX "IsPdfProcess: ImageFileName est NULL\n");
        return FALSE;
    }

    if (!ImageFileName->Buffer) {
        DbgPrint(LOG_PREFIX "IsPdfProcess: Buffer est NULL\n");
        return FALSE;
    }

    if (ImageFileName->Length < 14) {
        DbgPrint(LOG_PREFIX "IsPdfProcess: Longueur insuffisante (%u bytes)\n", ImageFileName->Length);
        return FALSE;
    }

    DbgPrint(LOG_PREFIX "IsPdfProcess: Verification de '%wZ' (len=%u)\n",
        ImageFileName, ImageFileName->Length);

    PWCHAR p = ImageFileName->Buffer + (ImageFileName->Length / sizeof(WCHAR)) - 7;

    if ((p[0] == L'p' || p[0] == L'P') &&
        (p[1] == L'd' || p[1] == L'D') &&
        (p[2] == L'f' || p[2] == L'F') &&
        (p[3] == L'.') &&
        (p[4] == L'e' || p[4] == L'E') &&
        (p[5] == L'x' || p[5] == L'X') &&
        (p[6] == L'e' || p[6] == L'E'))
    {
        DbgPrint(LOG_PREFIX "IsPdfProcess: *** MATCH PDF.EXE DETECTE ***\n");
        return TRUE;
    }

    DbgPrint(LOG_PREFIX "IsPdfProcess: Pas un pdf.exe\n");
    return FALSE;
}

VOID SendToExternalServiceAndDecide(
    PCUNICODE_STRING ProcessPath,
    PCUNICODE_STRING ParentPath,
    PCUNICODE_STRING CmdLine,
    BOOLEAN* Block
)
{
    DbgPrint(LOG_PREFIX "SendToExternalServiceAndDecide: ENTREE\n");

    if (ProcessPath && ProcessPath->Buffer) {
        DbgPrint(LOG_PREFIX "  ProcessPath: %wZ\n", ProcessPath);
    }
    else {
        DbgPrint(LOG_PREFIX "  ProcessPath: NULL\n");
    }

    if (ParentPath && ParentPath->Buffer) {
        DbgPrint(LOG_PREFIX "  ParentPath: %wZ\n", ParentPath);
    }

    if (CmdLine && CmdLine->Buffer) {
        DbgPrint(LOG_PREFIX "  CmdLine: %wZ\n", CmdLine);
    }

    if (IsPdfProcess(ProcessPath)) {
        *Block = TRUE;
        DbgPrint(LOG_PREFIX ">>> DECISION: BLOQUER pdf.exe <<<\n");
    }
    else {
        *Block = FALSE;
        DbgPrint(LOG_PREFIX "  Decision: Autoriser\n");
    }

    DbgPrint(LOG_PREFIX "SendToExternalServiceAndDecide: SORTIE\n");
}

VOID ProcessNotifyCallback(
    PEPROCESS Process,
    HANDLE ProcessId,
    PPS_CREATE_NOTIFY_INFO CreateInfo
)
{
    DbgPrint(LOG_PREFIX "=================================================\n");
    DbgPrint(LOG_PREFIX "ProcessNotifyCallback: NOUVEAU PROCESSUS\n");
    DbgPrint(LOG_PREFIX "  ProcessId: %p (PID: %llu)\n", ProcessId, (ULONG_PTR)ProcessId);
    DbgPrint(LOG_PREFIX "  PEPROCESS: %p\n", Process);

    if (!CreateInfo) {
        DbgPrint(LOG_PREFIX "  CreateInfo NULL = Processus en terminaison\n");
        DbgPrint(LOG_PREFIX "=================================================\n");
        return;
    }

    DbgPrint(LOG_PREFIX "  Processus en CREATION\n");

    if (CreateInfo->ImageFileName && CreateInfo->ImageFileName->Buffer) {
        DbgPrint(LOG_PREFIX "  ImageFileName: %wZ\n", CreateInfo->ImageFileName);
    }
    else {
        DbgPrint(LOG_PREFIX "  ImageFileName: NULL ou vide\n");
    }

    if (CreateInfo->CommandLine && CreateInfo->CommandLine->Buffer) {
        DbgPrint(LOG_PREFIX "  CommandLine: %wZ\n", CreateInfo->CommandLine);
    }
    else {
        DbgPrint(LOG_PREFIX "  CommandLine: NULL\n");
    }

    if (CreateInfo->ParentProcessId) {
        DbgPrint(LOG_PREFIX "  ParentProcessId: %llu\n", (ULONG_PTR)CreateInfo->ParentProcessId);
    }

    // Test si c'est pdf.exe
    if (CreateInfo->ImageFileName && IsPdfProcess(CreateInfo->ImageFileName)) {
        DbgPrint(LOG_PREFIX "**************************************\n");
        DbgPrint(LOG_PREFIX "*** BLOCAGE DE PDF.EXE EN COURS ! ***\n");
        DbgPrint(LOG_PREFIX "**************************************\n");

        CreateInfo->CreationStatus = STATUS_ACCESS_DENIED;

        DbgPrint(LOG_PREFIX "  CreationStatus definit a: STATUS_ACCESS_DENIED (0x%X)\n",
            STATUS_ACCESS_DENIED);
        DbgPrint(LOG_PREFIX "  Processus: %wZ\n", CreateInfo->ImageFileName);
    }
    else {
        DbgPrint(LOG_PREFIX "  -> Processus autorise\n");
    }

    DbgPrint(LOG_PREFIX "=================================================\n");
}

VOID DriverUnload(PDRIVER_OBJECT DriverObject)
{
    DbgPrint(LOG_PREFIX "================================================\n");
    DbgPrint(LOG_PREFIX "DriverUnload: DECHARGEMENT DU DRIVER\n");
    DbgPrint(LOG_PREFIX "  DriverObject: %p\n", DriverObject);

    NTSTATUS status = PsSetCreateProcessNotifyRoutineEx(ProcessNotifyCallback, TRUE);

    if (NT_SUCCESS(status)) {
        DbgPrint(LOG_PREFIX "  Callback desinscrit avec succes\n");
    }
    else {
        DbgPrint(LOG_PREFIX "  ERREUR desinscription callback: 0x%X\n", status);
    }

    DbgPrint(LOG_PREFIX "Driver HardShadow completement decharge\n");
    DbgPrint(LOG_PREFIX "================================================\n");
}

NTSTATUS DriverEntry(PDRIVER_OBJECT DriverObject, PUNICODE_STRING RegistryPath)
{
    DbgPrint(LOG_PREFIX "################################################\n");
    DbgPrint(LOG_PREFIX "###   DEMARRAGE DU DRIVER HARDSHADOW       ###\n");
    DbgPrint(LOG_PREFIX "################################################\n");
    DbgPrint(LOG_PREFIX "DriverEntry: INITIALISATION\n");
    DbgPrint(LOG_PREFIX "  DriverObject: %p\n", DriverObject);

    if (RegistryPath && RegistryPath->Buffer) {
        DbgPrint(LOG_PREFIX "  RegistryPath: %wZ\n", RegistryPath);
    }
    else {
        DbgPrint(LOG_PREFIX "  RegistryPath: NULL\n");
    }

    DbgPrint(LOG_PREFIX "  Configuration de DriverUnload...\n");
    DriverObject->DriverUnload = DriverUnload;
    DbgPrint(LOG_PREFIX "  DriverUnload configure a: %p\n", DriverUnload);

    DbgPrint(LOG_PREFIX "  Enregistrement du callback de processus...\n");
    NTSTATUS status = PsSetCreateProcessNotifyRoutineEx(ProcessNotifyCallback, FALSE);

    if (!NT_SUCCESS(status)) {
        DbgPrint(LOG_PREFIX "  *** ERREUR CRITIQUE ***\n");
        DbgPrint(LOG_PREFIX "  Echec enregistrement callback\n");
        DbgPrint(LOG_PREFIX "  Code erreur: 0x%X\n", status);
        DbgPrint(LOG_PREFIX "  INITIALISATION ECHOUEE\n");
        DbgPrint(LOG_PREFIX "################################################\n");
        return status;
    }

    DbgPrint(LOG_PREFIX "  Callback enregistre avec succes!\n");
    DbgPrint(LOG_PREFIX "  Callback address: %p\n", ProcessNotifyCallback);
    DbgPrint(LOG_PREFIX "\n");
    DbgPrint(LOG_PREFIX "  *** DRIVER PRET ***\n");
    DbgPrint(LOG_PREFIX "  Mode: Bloque tous les processus pdf.exe\n");
    DbgPrint(LOG_PREFIX "  Surveillance active...\n");
    DbgPrint(LOG_PREFIX "################################################\n");

    return STATUS_SUCCESS;
}