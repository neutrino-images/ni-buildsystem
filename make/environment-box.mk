#
# set up box environment for other makefiles
#
# -----------------------------------------------------------------------------

# - Coolstream ----------------------------------------------------------------

# BOXTYPE            coolstream
#                   /          \
# BOXSERIES       hd1          hd2
#                 /           /   \
# BOXFAMILY    nevis      apollo kronos
#               /        /     | |     \
# BOXMODEL   nevis apollo shiner kronos kronos_v2

# - Armbox --------------------------------------------------------------------

# BOXTYPE                      + ------- armbox -------- +
#                             /                           \
# BOXSERIES           + --- hd5x --- +                   hd6x
#                    /                \                    |
# BOXFAMILY       bcm7251s         bcm7252s          + hi3798mv200 +
#                /   |    \       /        \        /   |       |   \
# BOXMODEL   hd51 bre2ze4k h7 e4hdultra protek4k hd60 hd61 multibox multiboxse

# BOXTYPE                 armbox
#                           |
# BOXSERIES             edision4k
#                           |
# BOXFAMILY              bcm72604
#                     /     |      \
# BOXMODEL    osmini4k  osmio4k  osmio4kplus

# BOXTYPE         armbox + ------ + ---- + -------- + ------- + ---- +
#                /       |         \      \          \         \      \
# BOXSERIES  vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse
#               |        |          |      |          |         |      |
# BOXFAMILY  bcm7376  bcm7278       bcm7444s       bcm72604     bcm7252s
#               |        |          |      |          |         |      |
# BOXMODEL   vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse

# - Mipsbox --------------------------------------------------------------------

# BOXTYPE          mipsbox
#                 /
# BOXSERIES    vuduo
#                |
# BOXFAMILY   bcm7335
#                |
# BOXMODEL     vuduo

# -----------------------------------------------------------------------------

# assign by given BOXSERIES
ifneq ($(BOXSERIES),)
  ifeq ($(BOXSERIES),hd1)
    BOXTYPE = coolstream
    BOXFAMILY = nevis
    BOXMODEL = nevis
  else ifeq ($(BOXSERIES),hd2)
    BOXTYPE = coolstream
    BOXFAMILY = apollo
    BOXMODEL = apollo
  else ifeq ($(BOXSERIES),hd5x)
    BOXTYPE = armbox
    BOXFAMILY = bcm7251s
    BOXMODEL = hd51
  else ifeq ($(BOXSERIES),hd6x)
    BOXTYPE = armbox
    BOXFAMILY = hi3798mv200
    BOXMODEL = hd61
  else ifeq ($(BOXSERIES),vusolo4k)
    BOXTYPE = armbox
    BOXFAMILY = bcm7376
    BOXMODEL = vusolo4k
  else ifeq ($(BOXSERIES),vuduo4k)
    BOXTYPE = armbox
    BOXFAMILY = bcm7278
    BOXMODEL = vuduo4k
  else ifeq ($(BOXSERIES),vuduo4kse)
    BOXTYPE = armbox
    BOXFAMILY = bcm7444s
    BOXMODEL = vuduo4kse
  else ifeq ($(BOXSERIES),vuultimo4k)
    BOXTYPE = armbox
    BOXFAMILY = bcm7444s
    BOXMODEL = vuultimo4k
  else ifeq ($(BOXSERIES),vuzero4k)
    BOXTYPE = armbox
    BOXFAMILY = bcm72604
    BOXMODEL = vuzero4k
  else ifeq ($(BOXSERIES),vuuno4k)
    BOXTYPE = armbox
    BOXFAMILY = bcm7252s
    BOXMODEL = vuuno4k
  else ifeq ($(BOXSERIES),vuuno4kse)
    BOXTYPE = armbox
    BOXFAMILY = bcm7252s
    BOXMODEL = vuuno4kse
  else ifeq ($(BOXSERIES),edision4k)
    BOXTYPE = armbox
    BOXFAMILY = bcm72604
    BOXMODEL = osmio4k
  else ifeq ($(BOXSERIES),vuduo)
    BOXTYPE = mipsbox
    BOXFAMILY = bcm7335
    BOXMODEL = vuduo
  else
    $(error BOXSERIES '$(BOXSERIES)' not supported)
  endif

# assign by given BOXFAMILY
# Each BOXFAMILY picks one default BOXMODEL. bcm7252s and bcm7444s even
# span several BOXSERIES, i.e. different kernels and toolchains; set
# BOXMODEL instead to get any other box.
else ifneq ($(BOXFAMILY),)
  ifeq ($(BOXFAMILY),nevis)
    BOXTYPE = coolstream
    BOXSERIES = hd1
    BOXMODEL = nevis
  else ifeq ($(BOXFAMILY),apollo)
    BOXTYPE = coolstream
    BOXSERIES = hd2
    BOXMODEL = apollo
  else ifeq ($(BOXFAMILY),kronos)
    BOXTYPE = coolstream
    BOXSERIES = hd2
    BOXMODEL = kronos
  else ifeq ($(BOXFAMILY),bcm7251s)
    BOXTYPE = armbox
    BOXSERIES = hd5x
    BOXMODEL = hd51
  else ifeq ($(BOXFAMILY),bcm7252s)
    BOXTYPE = armbox
    BOXSERIES = hd5x
    BOXMODEL = e4hdultra
    BOXFAMILY_AMBIGUOUS = e4hdultra protek4k vuuno4k vuuno4kse
  else ifeq ($(BOXFAMILY),hi3798mv200)
    BOXTYPE = armbox
    BOXSERIES = hd6x
    BOXMODEL = hd61
  else ifeq ($(BOXFAMILY),bcm7376)
    BOXTYPE = armbox
    BOXSERIES = vusolo4k
    BOXMODEL = vusolo4k
  else ifeq ($(BOXFAMILY),bcm7278)
    BOXTYPE = armbox
    BOXSERIES = vuduo4k
    BOXMODEL = vuduo4k
  else ifeq ($(BOXFAMILY),bcm7444s)
    BOXTYPE = armbox
    BOXSERIES = vuultimo4k
    BOXMODEL = vuultimo4k
    BOXFAMILY_AMBIGUOUS = vuduo4kse vuultimo4k
  else ifeq ($(BOXFAMILY),bcm72604)
    BOXTYPE = armbox
    BOXSERIES = vuzero4k
    BOXMODEL = vuzero4k
    BOXFAMILY_AMBIGUOUS = vuzero4k osmini4k osmio4k osmio4kplus
  else ifeq ($(BOXFAMILY),bcm7335)
    BOXTYPE = mipsbox
    BOXSERIES = vuduo
    BOXMODEL = vuduo
  else
    $(error BOXFAMILY '$(BOXFAMILY)' not supported)
  endif
  ifneq ($(BOXFAMILY_AMBIGUOUS),)
    ifeq ($(MAKELEVEL),0)
      $(info BOXFAMILY $(BOXFAMILY) covers $(BOXFAMILY_AMBIGUOUS); using BOXMODEL $(BOXMODEL), set BOXMODEL to choose another)
    endif
  endif

# assign by given BOXMODEL
else ifneq ($(BOXMODEL),)
  ifeq ($(BOXMODEL),$(filter $(BOXMODEL),nevis))
    BOXTYPE = coolstream
    BOXSERIES = hd1
    BOXFAMILY = nevis
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),apollo shiner))
    BOXTYPE = coolstream
    BOXSERIES = hd2
    BOXFAMILY = apollo
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),kronos kronos_v2))
    BOXTYPE = coolstream
    BOXSERIES = hd2
    BOXFAMILY = kronos
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),hd51 bre2ze4k h7))
    BOXTYPE = armbox
    BOXSERIES = hd5x
    BOXFAMILY = bcm7251s
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),e4hdultra protek4k))
    BOXTYPE = armbox
    BOXSERIES = hd5x
    BOXFAMILY = bcm7252s
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),hd60 hd61 multibox multiboxse))
    BOXTYPE = armbox
    BOXSERIES = hd6x
    BOXFAMILY = hi3798mv200
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),osmini4k osmio4k osmio4kplus))
    BOXTYPE = armbox
    BOXSERIES = edision4k
    BOXFAMILY = bcm72604
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vusolo4k))
    BOXTYPE = armbox
    BOXSERIES = vusolo4k
    BOXFAMILY = bcm7376
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vuduo4k))
    BOXTYPE = armbox
    BOXSERIES = vuduo4k
    BOXFAMILY = bcm7278
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vuduo4kse))
    BOXTYPE = armbox
    BOXSERIES = vuduo4kse
    BOXFAMILY = bcm7444s
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vuultimo4k))
    BOXTYPE = armbox
    BOXSERIES = vuultimo4k
    BOXFAMILY = bcm7444s
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vuzero4k))
    BOXTYPE = armbox
    BOXSERIES = vuzero4k
    BOXFAMILY = bcm72604
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vuuno4k))
    BOXTYPE = armbox
    BOXSERIES = vuuno4k
    BOXFAMILY = bcm7252s
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vuuno4kse))
    BOXTYPE = armbox
    BOXSERIES = vuuno4kse
    BOXFAMILY = bcm7252s
  else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vuduo))
    BOXTYPE = mipsbox
    BOXSERIES = vuduo
    BOXFAMILY = bcm7335
  else
    $(error BOXMODEL '$(BOXMODEL)' not supported)
  endif

endif

# -----------------------------------------------------------------------------

ifeq ($(BOXTYPE),coolstream)
  BOXTYPE_SC = cst
else ifeq ($(BOXTYPE),armbox)
  BOXTYPE_SC = arm
else ifeq ($(BOXTYPE),mipsbox)
  BOXTYPE_SC = mips
else
  $(error BOXTYPE '$(BOXTYPE)' not supported)
endif

# -----------------------------------------------------------------------------

ifeq ($(BOXMODEL),nevis)
  BOXNAME = "HD1, BSE, Neo, Neo², Zee"
else ifeq ($(BOXMODEL),apollo)
  BOXNAME = "Tank"
else ifeq ($(BOXMODEL),shiner)
  BOXNAME = "Trinity"
else ifeq ($(BOXMODEL),kronos)
  BOXNAME = "Zee², Trinity V2"
else ifeq ($(BOXMODEL),kronos_v2)
  BOXNAME = "Link, Trinity Duo"
else ifeq ($(BOXMODEL),hd51)
  BOXNAME = "AX/Mut@nt HD51"
else ifeq ($(BOXMODEL),bre2ze4k)
  BOXNAME = "WWIO BRE2ZE4K"
else ifeq ($(BOXMODEL),h7)
  BOXNAME = "Air Digital Zgemma H7"
else ifeq ($(BOXMODEL),e4hdultra)
  BOXNAME = "AXAS E4HD 4K Ultra"
else ifeq ($(BOXMODEL),protek4k)
  BOXNAME = "Protek 4K UHD"
else ifeq ($(BOXMODEL),hd60)
  BOXNAME = "AX/Mut@nt HD60"
else ifeq ($(BOXMODEL),hd61)
  BOXNAME = "AX/Mut@nt HD61"
else ifeq ($(BOXMODEL),multibox)
  BOXNAME = "Maxytec Multibox 4K"
else ifeq ($(BOXMODEL),multiboxse)
  BOXNAME = "Maxytec Multibox SE 4K"
else ifeq ($(BOXMODEL),osmini4k)
  BOXNAME = "Edision OS mini 4K"
else ifeq ($(BOXMODEL),osmio4k)
  BOXNAME = "Edision OS mio 4K"
else ifeq ($(BOXMODEL),osmio4kplus)
  BOXNAME = "Edision OS mio+ 4K"
else ifeq ($(BOXMODEL),vusolo4k)
  BOXNAME = "VU+ Solo 4K"
else ifeq ($(BOXMODEL),vuduo4k)
  BOXNAME = "VU+ Duo 4K"
else ifeq ($(BOXMODEL),vuduo4kse)
  BOXNAME = "VU+ Duo 4K SE"
else ifeq ($(BOXMODEL),vuultimo4k)
  BOXNAME = "VU+ Ultimo 4K"
else ifeq ($(BOXMODEL),vuzero4k)
  BOXNAME = "VU+ Zero 4K"
else ifeq ($(BOXMODEL),vuuno4k)
  BOXNAME = "VU+ Uno 4K"
else ifeq ($(BOXMODEL),vuuno4kse)
  BOXNAME = "VU+ Uno 4K SE"
else ifeq ($(BOXMODEL),vuduo)
  BOXNAME = "VU+ Duo"
endif

BOXMODELS  = nevis apollo shiner kronos kronos_v2
BOXMODELS += hd51 bre2ze4k h7
BOXMODELS += e4hdultra protek4k
BOXMODELS += hd60 hd61 multibox multiboxse
BOXMODELS += osmini4k osmio4k osmio4kplus
BOXMODELS += vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse
BOXMODELS += vuduo

# -----------------------------------------------------------------------------

ifndef BOXTYPE
  $(error BOXTYPE not set)
endif
ifndef BOXTYPE_SC
  $(error BOXTYPE_SC not set)
endif
ifndef BOXSERIES
  $(error BOXSERIES not set)
endif
ifndef BOXFAMILY
  $(error BOXFAMILY not set)
endif
ifndef BOXMODEL
  $(error BOXMODEL not set)
endif
ifndef BOXNAME
  $(error BOXNAME not set)
endif
