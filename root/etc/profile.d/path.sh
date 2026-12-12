case ":$PATH:" in
  *:/run/live/medium/bin:*) ;;
  *) PATH="${PATH:+$PATH:}/run/live/medium/bin" ;;
esac
export PATH
