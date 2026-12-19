# AMD Ryzen CPUs.
{
  # Enable AMD P-State driver for better power/performance balance
  boot.kernelParams = [
    "amd_pstate=active" # Use AMD P-State EPP driver
  ];
}
