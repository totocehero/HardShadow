#include <ntddk.h>

VOID DriverUnload(PDRIVER_OBJECT DriverObject)
{
    UNREFERENCED_PARAMETER(DriverObject);
    DbgPrint("[TestMinimal] Driver unloading\n");
}

NTSTATUS DriverEntry(PDRIVER_OBJECT DriverObject, PUNICODE_STRING RegistryPath)
{
    UNREFERENCED_PARAMETER(RegistryPath);

    DbgPrint("[TestMinimal] ========================================\n");
    DbgPrint("[TestMinimal] DRIVER LOADING - NO CALLBACKS\n");
    DbgPrint("[TestMinimal] ========================================\n");

    DriverObject->DriverUnload = DriverUnload;

    DbgPrint("[TestMinimal] Driver loaded successfully!\n");

    return STATUS_SUCCESS;
}