lines = open('lib/widgets/o2_map_widget.dart').readlines()

for i, line in enumerate(lines):
    if "      child: GlassPanel(" in line:
        pass
    if line.strip() == "    );" and lines[i+1].strip() == "}" and lines[i+2].strip() == "}":
        # It's currently:
        #     );
        #   }
        # }
        # And we want to insert another `),`?
        pass

