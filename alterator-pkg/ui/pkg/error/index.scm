(document:surround "/std/frame")
(document:insert "/std/functions")

(label (format #f "<font color=\"red\"><b>~A:</b></font><br/><pre>~A</pre><br/>~A~%" 
               (_ "Critical error during install")
               (or (global 'message) (_ "Unknown"))
               (_ "Press 'Next' button to continue"))
       align "center")
