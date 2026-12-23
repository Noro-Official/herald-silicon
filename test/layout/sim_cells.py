"""Makes the foundry's cell models usable in Icarus, which has no delayed signals from timing checks. usage: in.v out.v"""
import re,sys
s=open(sys.argv[1]).read()
s=re.sub(r'\n[^\n]*\$(setuphold|recrem|width|setup|hold|recovery|removal)[^;]*;','',s).replace('delayed_','dly_')
s=re.sub(r'wire ((?:dly_\w+(?:, *)?)+);',lambda m:' '.join(f'wire {x.strip()}; assign {x.strip()}={x.strip()[4:]};' for x in m[1].split(',')),s)
open(sys.argv[2],'w').write(s.replace('reg notifier;','reg notifier=0;'))
