#!/bin/ksh
#
# Script to prepare a dmg bundle with application for distribution
#
DIR=`dirname $0`/..
cd $DIR

if [ ! -d ~/Applications/VideoPlayer.app ]
then
  echo "VideoPlayer.app not found under ~/Applications"
  exit 1
fi

withMakeDmg()
{
  if [ ! -d /tmp/make_dmg ]
  then
    (cd /tmp; hg clone https://bitbucket.org/rgl/make_dmg)
  fi

  rm -rf /tmp/make_dmg/VideoPlayer.app
  rm -rf /tmp/make_dmg/VideoPlayer*.dmg
  \cp -Rp ~/Applications/VideoPlayer.app /tmp/make_dmg
  \cp resources/images/Icon.icns /tmp/make_dmg
  \cp resources/images/background.jpg /tmp/make_dmg/
  (cd /tmp/make_dmg;
    ./make_dmg \
    -image background.jpg \
    -volname "VideoPlayer Installer" \
    -volicon Icon.icns \
    -file 144,144 VideoPlayer.app \
    -symlink 416,144 /Applications \
    -convert UDBZ \
    VideoPlayer.dmg)
  mv /tmp/make_dmg/VideoPlayer.dmg ~/projects/cpp/products/
}

withMakeDmg
echo "Created ~/projects/cpp/products/VideoPlayer.dmg"
