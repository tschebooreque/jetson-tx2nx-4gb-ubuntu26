import sys
src, dst = sys.argv[1], sys.argv[2]
s = open(src).read()
def rep(a, b):
    global s
    assert s.count(a) == 1, a[:50]
    s = s.replace(a, b)
rep('#!/bin/bash\n', '#!/bin/bash\n# TX2 NX / Ubuntu 26.04 / kernel 5.10: NVIDIA R32.7 jetson_clocks with the fan on hwmon "pwmfan" (pwm1),\n# fan temperature control = thermal zones a57/denver/gpu (disabled while clocks are maxed), no EMC iso cap node.\n')
rep('''	TARGET_PWM="/sys/devices/pwm-fan/target_pwm"
	TEMP_CONTROL="/sys/devices/pwm-fan/temp_control"''',
'''	FAN_HWMON="$(grep -l '^pwmfan$' /sys/class/hwmon/hwmon*/name 2>/dev/null | head -n 1)"
	TARGET_PWM="${FAN_HWMON%/name}/pwm1"
	TEMP_CONTROL=""
	FAN_ZONES=""
	for z in /sys/class/thermal/thermal_zone*; do
		case "$(cat "${z}/type" 2>/dev/null)" in a57|denver|gpu) FAN_ZONES="${FAN_ZONES} ${z}/mode";; esac
	done''')
rep('''			store "${TARGET_PWM}"
			store "${TEMP_CONTROL}"
			;;''', '''			for zm in ${FAN_ZONES}; do store "${zm}"; done
			store "${TARGET_PWM}"
			;;''')
rep('''			if [ -w "${TEMP_CONTROL}" ]; then
				echo "0" > "${TEMP_CONTROL}"
			fi
			echo "${FAN_SPEED}" > "${TARGET_PWM}"
			;;
	esac

	if [ "${SOCFAMILY}" = "tegra194" -a "${machine}" = "Clara-AGX" ]; then''', '''			for zm in ${FAN_ZONES}; do echo disabled > "${zm}"; done
			echo "${FAN_SPEED}" > "${TARGET_PWM}"
			;;
	esac

	if [ "${SOCFAMILY}" = "tegra194" -a "${machine}" = "Clara-AGX" ]; then''')
rep('''		emc_cap=`cat "${EMC_ISO_CAP}"`''', '''		emc_cap=`cat "${EMC_ISO_CAP}" 2>/dev/null || echo 0`''')
s = s.replace("#!/bin/bash\n", "#!/bin/bash\nshopt -s nullglob  # no cpuidle states in this kernel\n", 1)
open(dst, "w").write(s)
print("ok")
