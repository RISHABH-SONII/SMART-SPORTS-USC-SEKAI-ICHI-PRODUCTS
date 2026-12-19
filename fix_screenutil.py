import re

with open("lib/bookings/widgets/player_card.dart", "r") as f:
    content = f.read()

# Add import if missing
if "flutter_screenutil" not in content:
    content = content.replace(
        "import 'package:flutter/material.dart';",
        "import 'package:flutter/material.dart';\nimport 'package:flutter_screenutil/flutter_screenutil.dart';"
    )

# Remove const from EdgeInsets, BorderRadius, Radius, SizedBox
content = re.sub(r'const\s+(EdgeInsets)', r'\1', content)
content = re.sub(r'const\s+(BorderRadius)', r'\1', content)
content = re.sub(r'const\s+(Radius)', r'\1', content)
content = re.sub(r'const\s+(SizedBox)', r'\1', content)
content = re.sub(r'const\s+(TextStyle)', r'\1', content)

# Replace specific dimensions
content = re.sub(r'EdgeInsets\.symmetric\(\s*vertical:\s*(\d+)\s*\)', r'EdgeInsets.symmetric(vertical: \1.h)', content)
content = re.sub(r'EdgeInsets\.symmetric\(\s*horizontal:\s*(\d+)\s*,\s*vertical:\s*(\d+)\s*\)', r'EdgeInsets.symmetric(horizontal: \1.w, vertical: \2.h)', content)
content = re.sub(r'EdgeInsets\.fromLTRB\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)', r'EdgeInsets.fromLTRB(\1.w, \2.h, \3.w, \4.h)', content)
content = re.sub(r'EdgeInsets\.all\(\s*(\d+)\s*\)', r'EdgeInsets.all(\1.w)', content)

content = re.sub(r'BorderRadius\.circular\(\s*(\d+)\s*\)', r'BorderRadius.circular(\1.r)', content)
content = re.sub(r'Radius\.circular\(\s*(\d+)\s*\)', r'Radius.circular(\1.r)', content)

content = re.sub(r'SizedBox\(\s*width:\s*(\d+)\s*\)', r'SizedBox(width: \1.w)', content)
content = re.sub(r'SizedBox\(\s*height:\s*(\d+)\s*\)', r'SizedBox(height: \1.h)', content)

# fontSize
content = re.sub(r'fontSize:\s*(\d+)\s*,', r'fontSize: \1.sp,', content)

# specific widths and heights not in SizedBox
content = re.sub(r'width:\s*44\s*,', r'width: 44.w,', content)
content = re.sub(r'height:\s*44\s*,', r'height: 44.w,', content)  # Avatar should be perfectly circular, use .w for both
content = re.sub(r'Icon\(([^,]+),\s*size:\s*(\d+)', r'Icon(\1, size: \2.sp', content)

with open("lib/bookings/widgets/player_card.dart", "w") as f:
    f.write(content)
