
& "C:\Program Files\Microsoft Visual Studio\2022\Professional\VC\Tools\MSVC\14.44.35207\bin\Hostx64\x64\link.exe" /DRIVER /ENTRY:DriverEntry /SUBSYSTEM:NATIVE /MACHINE:X64   /LIBPATH:"C:\Users\Administrator\.nuget\packages\microsoft.windows.wdk.x64\10.0.26100.6584\c\Lib\10.0.26100.0\km\x64"   /OUT:HardShadow.sys   "C:\Users\Administrator\source\repos\HardShadowKdmf\HardShadow\x64\Release\hardShadow.obj"   ntoskrnl.lib hal.lib



"C:\Users\Administrator\.nuget\packages\microsoft.windows.sdk.cpp\10.0.26100.1\c\bin\10.0.26100.0\x64\MakeCert.exe" -r -pe -ss PrivateCertStore -n "CN=TestDriverCert" TestDriverCert.cer


"C:\Users\Administrator\.nuget\packages\microsoft.windows.sdk.cpp\10.0.26100.1\c\bin\10.0.26100.0\x64\signtool.exe" sign /a /v /s PrivateCertStore /n "TestDriverCert" /t http://timestamp.digicert.com HardShadow.sys

& "C:\Users\Administrator\.nuget\packages\microsoft.windows.sdk.cpp\10.0.26100.1\c\bin\10.0.26100.0\x64\signtool.exe"   verify /kp /v HardShadow.sys