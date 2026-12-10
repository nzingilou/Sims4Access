package widgets.Gameplay.SimCamera
{
   import flash.display.Graphics;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import flash.text.TextField;
   import flash.utils.getDefinitionByName;
   import gamedata.Gameplay.SimCamera.PhotographyStateData;
   import gamedata.Gameplay.SimCamera.SimCameraFilterData;
   import olympus.constants.ActionCodes;
   import olympus.controllers.SelectableGroup;
   import olympus.core.Ticker;
   import olympus.core.TickerObject;
   import olympus.core.widget.WidgetBase;
   import olympus.data.SelectableArrayDataFeed;
   import olympus.events.GridEvent;
   import olympus.events.PushButtonEvent;
   import olympus.events.SmoothSliderEvent;
   import olympus.extensions.MouseKeyboardVisibilityExtension;
   import olympus.extensions.Selectability;
   import olympus.gamepad.EnterParams;
   import olympus.gamepad.LayoutAPI;
   import olympus.gamepad.NavManager;
   import olympus.gui.buttons.Button;
   import olympus.gui.grids.SelectionGrid;
   import olympus.gui.sliders.Slider;
   import olympus.input.GamepadAnalogSticks;
   import olympus.input.IInputFocusable;
   import olympus.input.InputAction;
   import olympus.input.InputTrigger;
   import olympus.input.adapters.BidirectionalGroupAdapter;
   import olympus.input.adapters.GridInputAdapter;
   import olympus.input.adapters.InputAdapterFactory;
   import olympus.io.CommunicationManager;
   import olympus.layout.GridLayout;
   import olympus.localization.KeysConsole;
   import olympus.localization.KeysGP;
   import olympus.localization.KeysPhotography;
   import olympus.localization.LocKey;
   import olympus.utils.DisplayObjectUtils;
   import olympus.utils.SystemUtils;
   import widgets.Gameplay.SimCamera.constants.SimCameraTunables;
   import widgets.Gameplay.SimCamera.controls.CameraFilterCellView;
   import widgets.Gameplay.SimCamera.controls.CameraMoodSelector;
   import widgets.Gameplay.gamepad.GameplayActionCodes;
   import widgets.Gameplay.gamepad.adapters.SimCameraInputAdapter;
   
   public class SimCameraMain extends WidgetBase
   {
      
      public var btnClose:Button;
      
      public var btnRotateRight:Button;
      
      public var btnRotateLeft:Button;
      
      public var btnPitchUp:Button;
      
      public var btnPitchDown:Button;
      
      public var btnOrientation:Button;
      
      public var btnCamera:Button;
      
      public var btnFlash:Button;
      
      public var btnExpandFilters:Button;
      
      public var mcFilterGrid:SelectionGrid;
      
      public var mcMoodSelector:CameraMoodSelector;
      
      public var btnSmall:Button;
      
      public var btnMedium:Button;
      
      public var btnLarge:Button;
      
      public var mcZoomSlider:Slider;
      
      public var mcSimRotationSlider:Slider;
      
      public var btnZoomIn:Button;
      
      public var btnZoomOut:Button;
      
      public var mcCameraBackground:MovieClip;
      
      public var mcMoveBackground:MovieClip;
      
      public var mcSizeBackground:MovieClip;
      
      public var mcRotateBackground:MovieClip;
      
      public var mcZoomBackground:MovieClip;
      
      public var mcFilterBackground:MovieClip;
      
      public var txtPhotosRemaining:TextField;
      
      protected var mInputAdapter:SimCameraInputAdapter;
      
      protected var mPhotoSizeAdapter:BidirectionalGroupAdapter;
      
      protected var mFilterAdapter:GridInputAdapter;
      
      protected var mPoseAdapter:GridInputAdapter;
      
      protected var mSelfieTickerObj:TickerObject;
      
      protected var mSimRotationValue:Number = 0;
      
      protected var mZoomDir:int = 0;
      
      protected var mbPoseSelected:* = false;
      
      protected var mLastVerticalMoveVelocity:Number = 0;
      
      public var mcCameraGraphics:Sprite;
      
      protected var mPhotoSizeSelectionGroup:SelectableGroup;
      
      protected var mStateData:PhotographyStateData;
      
      protected var mbLandscapeMode:Boolean = true;
      
      protected var mCameraRect:Rectangle;
      
      protected var mbIsCameraRotating:Boolean = false;
      
      protected var mbIsCameraZooming:Boolean;
      
      protected var mQuality:int;
      
      protected var mbIsZoomSliderDragging:Boolean = false;
      
      protected var mbIsSimSliderDragging:Boolean = false;
      
      protected var mOrigCameraBackgroundHeight:Number = 0;
      
      public function SimCameraMain()
      {
         super();
         this.mOrigCameraBackgroundHeight = this.mcCameraBackground.height;
      }
      
      override public function Initialize() : void
      {
         var _loc3_:Boolean = false;
         super.Initialize();
         this.mStateData = new PhotographyStateData(CommunicationManager.CallGameService("GetPhotographyStateData",null));
         var _loc1_:Number = this.mStateData.aspect_ratio_x;
         var _loc2_:Number = this.mStateData.aspect_ratio_y;
         if(this.mStateData.orientation == PhotographyStateData.PHOTO_ORIENTATION_LANDSCAPE)
         {
            _loc3_ = _loc1_ >= _loc2_;
            if(!_loc3_)
            {
               this.mStateData.aspect_ratio_x = _loc2_;
               this.mStateData.aspect_ratio_y = _loc1_;
            }
         }
         else
         {
            _loc3_ = false;
         }
         this.mbLandscapeMode = _loc3_;
         var _loc4_:Button = this.btnExpandFilters;
         _loc4_.Selected = false;
         _loc4_.addEventListener(PushButtonEvent.CLICK,this.OnFilterExpandClicked,false,0,true);
         _loc4_.TooltipExt.SetText(KeysPhotography.FILTER_BUTTON_CLOSED);
         _loc4_ = this.btnFlash;
         _loc4_.Selected = true;
         _loc4_.addEventListener(PushButtonEvent.CLICK,this.OnFlashClicked,false,0,true);
         _loc4_.TooltipExt.SetText(KeysPhotography.FLASH_SELECTED);
         this.btnClose.addEventListener(PushButtonEvent.CLICK,this.OnCloseClicked,false,0,true);
         _loc4_ = this.btnCamera;
         _loc4_.addEventListener(PushButtonEvent.CLICK,this.OnCameraClicked,false,0,true);
         _loc4_.TooltipExt.SetText(KeysPhotography.TAKE_PICTURE);
         _loc4_ = this.btnOrientation;
         _loc4_.addEventListener(PushButtonEvent.CLICK,this.OnOrientationClicked,false,0,true);
         _loc4_.TooltipExt.SetText(KeysPhotography.ORIENTATION);
         _loc4_ = this.btnZoomIn;
         _loc4_.addEventListener(PushButtonEvent.PRESS,this.OnZoomInPress,false,0,true);
         _loc4_.addEventListener(PushButtonEvent.RELEASE_OUT,this.OnZoomReleaseOutside,false,0,true);
         _loc4_.addEventListener(PushButtonEvent.CLICK,this.OnZoomIn,false,0,true);
         _loc4_.TooltipExt.SetText(KeysGP.CAMERA_CONTROL_ZOOM_IN);
         _loc4_ = this.btnZoomOut;
         _loc4_.addEventListener(PushButtonEvent.PRESS,this.OnZoomOutPress,false,0,true);
         _loc4_.addEventListener(PushButtonEvent.RELEASE_OUT,this.OnZoomReleaseOutside,false,0,true);
         _loc4_.addEventListener(PushButtonEvent.CLICK,this.OnZoomOut,false,0,true);
         _loc4_.TooltipExt.SetText(KeysGP.CAMERA_CONTROL_ZOOM_OUT);
         _loc4_ = this.btnRotateLeft;
         _loc4_.TooltipExt.SetText(KeysPhotography.CAMERA_ROTATE_LEFT);
         _loc4_ = this.btnRotateRight;
         _loc4_.TooltipExt.SetText(KeysPhotography.CAMERA_ROTATE_RIGHT);
         _loc4_ = this.btnPitchUp;
         _loc4_.TooltipExt.SetText(KeysPhotography.CAMERA_PITCH_UP);
         _loc4_ = this.btnPitchDown;
         _loc4_.TooltipExt.SetText(KeysPhotography.CAMERA_PITCH_DOWN);
         var _loc5_:SelectableGroup = new SelectableGroup();
         this.mPhotoSizeSelectionGroup = _loc5_;
         _loc4_ = this.btnSmall;
         _loc4_.Selected = false;
         _loc4_.TooltipExt.SetText(KeysPhotography.SMALL_PHOTO);
         _loc4_ = this.btnMedium;
         _loc4_.Selected = false;
         _loc4_.TooltipExt.SetText(KeysPhotography.MEDIUM_PHOTO);
         _loc4_ = this.btnLarge;
         _loc4_.Selected = false;
         _loc4_.TooltipExt.SetText(KeysPhotography.LARGE_PHOTO);
         _loc5_.Add(this.btnSmall,true);
         _loc5_.Add(this.btnMedium,true);
         _loc5_.Add(this.btnLarge,true);
         _loc5_.SetSelectionAs(this.btnSmall);
         var _loc6_:SelectableArrayDataFeed = new SelectableArrayDataFeed();
         var _loc7_:GridLayout = new GridLayout(false,true,2);
         this.mcFilterGrid.InitializeSelectionGrid(_loc6_,CameraFilterCellView,false,null,_loc7_,false,true,true);
         this.mcFilterGrid.SetSelectionGridListener(PushButtonEvent.CLICK);
         this.mcFilterGrid.addEventListener(GridEvent.SELECTION_UPDATE,this.OnFilterClick);
         this.mcFilterGrid.visible = false;
         this.mcFilterBackground.visible = false;
         var _loc8_:Slider = this.mcZoomSlider;
         _loc8_.SetValueRange(0,1);
         _loc8_.addEventListener(SmoothSliderEvent.SLIDE,this.OnZoomSliderSlide,false,0,true);
         _loc8_.addEventListener(SmoothSliderEvent.SNAP,this.OnZoomSliderSnap,false,0,true);
         _loc8_.addEventListener(SmoothSliderEvent.DRAG_START,this.OnZoomSliderDragStateChange,false,0,true);
         _loc8_.addEventListener(SmoothSliderEvent.DRAG_END,this.OnZoomSliderDragStateChange,false,0,true);
         _loc8_.mcThumb.TooltipExt.SetText(KeysGP.CAMERA_CONTROL_ZOOM_DRAG);
         _loc8_ = this.mcSimRotationSlider;
         _loc8_.SetValueRange(0,360,SimCameraTunables.CAMERA_SIM_ROTATION_SNAP_INTERVAL);
         _loc8_.addEventListener(SmoothSliderEvent.SLIDE,this.OnSimRotationSlide,false,0,true);
         _loc8_.addEventListener(SmoothSliderEvent.SNAP,this.OnSimRotationSnap,false,0,true);
         _loc8_.addEventListener(SmoothSliderEvent.DRAG_START,this.OnSimRotationDragStateChange,false,0,true);
         _loc8_.addEventListener(SmoothSliderEvent.DRAG_END,this.OnSimRotationDragStateChange,false,0,true);
         _loc8_.mcThumb.TooltipExt.SetText(KeysPhotography.SIM_ROTATION_DRAG,{"simId":CommunicationManager.CallGameService("GetActiveSim",null,true) as String});
         AddMessageListener("NotifyMainCameraZoomChanged",this.OnZoomChanged);
         AddMessageListener("NotifyCameraSimRotationChanged",this.OnRotationChanged);
         AddMessageListener("SimCameraTakePhoto",this.OnCameraClicked);
         _loc6_.AddItemsFromIterable(SimCameraTunables.SIM_CAMERA_FILTER_DATA);
         _loc6_.SetSelectionState(0,true);
         this.mcCameraGraphics = new Sprite();
         addChildAt(this.mcCameraGraphics,0);
         if(SystemUtils.UsingMouseKeyboard)
         {
            CommunicationManager.AddMessageListener("UsingControllerToggled",this.HandleUsingControllerToggled,this);
         }
         if(!SystemUtils.UsingController)
         {
            this.AddButtonEventListeners();
            _loc8_.SnapInterval = SimCameraTunables.CAMERA_ZOOM_SNAP_INTERVAL;
         }
         addEventListener(Event.ENTER_FRAME,this.OnEnterFrame,false,0,true);
         this.DrawCameraUI();
         if(SystemUtils.UsingConsoleInputMode)
         {
            this.InitGamepad();
         }
      }
      
      protected function OnEnterFrame(param1:Event = null) : void
      {
         removeEventListener(Event.ENTER_FRAME,this.OnEnterFrame,false);
         this.mcMoodSelector.SetData(this.mStateData);
      }
      
      override public function HandleStageResized(param1:Number, param2:Number) : void
      {
         super.HandleStageResized(param1,param2);
         this.DrawCameraUI();
      }
      
      protected function UpdateRemainingPhotos(param1:uint) : void
      {
         this.mStateData.max_photos = param1;
         this.txtPhotosRemaining.text = KeysPhotography.PHOTOS_REMAINING.toString(this.mStateData.max_photos);
      }
      
      protected function DrawCameraUI() : void
      {
         var _loc5_:PhotographyStateData = null;
         var _loc11_:Rectangle = null;
         var _loc12_:Number = NaN;
         var _loc13_:Number = NaN;
         var _loc14_:Number = NaN;
         var _loc15_:Number = NaN;
         var _loc20_:Number = NaN;
         var _loc25_:Number = NaN;
         var _loc27_:Number = NaN;
         var _loc42_:Number = NaN;
         var _loc44_:Number = NaN;
         var _loc45_:Number = NaN;
         var _loc46_:Number = NaN;
         var _loc47_:Number = NaN;
         if(!this.mcCameraGraphics)
         {
            return;
         }
         var _loc1_:Graphics = this.mcCameraGraphics.graphics;
         var _loc2_:Number = LayoutAPI.StageWidth;
         var _loc3_:Number = LayoutAPI.StageHeight;
         var _loc4_:Boolean = this.mStateData.ShowMoodCategories;
         _loc1_.clear();
         _loc1_.beginFill(SimCameraTunables.CAMERA_BACKGROUND_COLOR,SimCameraTunables.CAMERA_BACKGROUND_OPACITY);
         _loc1_.drawRect(DisplayObjectUtils.MODALITY_BLEED_NEG_HALF,DisplayObjectUtils.MODALITY_BLEED_NEG_HALF,_loc2_ + DisplayObjectUtils.MODALITY_BLEED,_loc3_ + DisplayObjectUtils.MODALITY_BLEED);
         _loc5_ = this.mStateData;
         var _loc6_:Number = _loc5_.aspect_ratio_x != 0 && _loc5_.aspect_ratio_y != 0 ? _loc5_.AspectRatio : SimCameraTunables.CAMERA_RATIO;
         var _loc7_:Number = SimCameraTunables.CAMERA_SCREEN_PERCENTAGE_LONG_SIDE;
         var _loc8_:Number = _loc7_ * _loc6_;
         var _loc9_:Number = this.mbLandscapeMode ? _loc7_ * _loc2_ : _loc8_ * _loc2_;
         var _loc10_:Number = this.mbLandscapeMode ? _loc8_ / _loc7_ * _loc9_ : _loc7_ / _loc8_ * _loc9_;
         if(_loc10_ > _loc3_ * 0.8)
         {
            _loc10_ = this.mbLandscapeMode ? _loc8_ * _loc3_ : _loc7_ * _loc3_;
            _loc9_ = this.mbLandscapeMode ? _loc7_ / _loc8_ * _loc10_ : _loc8_ / _loc7_ * _loc10_;
         }
         _loc9_ = Math.round(_loc9_);
         _loc10_ = Math.round(_loc10_);
         _loc11_ = new Rectangle(0,0,_loc9_,_loc10_);
         _loc12_ = _loc9_ * 0.5;
         _loc13_ = _loc10_ * 0.5;
         _loc14_ = _loc2_ * 0.5;
         _loc15_ = _loc3_ * 0.5;
         _loc1_.lineStyle(1,16777215,0.75);
         var _loc16_:Number = _loc14_ - _loc12_;
         var _loc17_:Number = _loc15_ - _loc13_;
         var _loc18_:Number = _loc14_ + _loc12_;
         var _loc19_:Number = _loc15_ + _loc13_ + SimCameraTunables.BOTTOM_BUTTON_Y_OFFSET;
         this.mCameraRect = new Rectangle(_loc16_,_loc17_,_loc9_,_loc10_);
         _loc1_.drawRect(_loc14_ - _loc12_,_loc15_ - _loc13_,_loc11_.width,_loc11_.height);
         _loc1_.endFill();
         _loc20_ = 0;
         var _loc21_:Number = 0;
         var _loc22_:Number = 0;
         var _loc23_:Number = SimCameraTunables.SIZE_BUTTON_X_OFFSET;
         var _loc24_:Number = this.btnSmall.y - this.btnLarge.y;
         _loc25_ = this.btnMedium.y - this.btnLarge.y;
         var _loc26_:Number = this.btnMedium.x - this.btnSmall.x;
         _loc27_ = this.btnLarge.x - this.btnSmall.x;
         this.btnSmall.x = _loc16_ + _loc23_;
         this.btnMedium.x = _loc16_ + _loc23_ + _loc26_;
         this.btnLarge.x = _loc16_ + _loc23_ + _loc27_;
         this.btnLarge.y = _loc19_;
         this.btnMedium.y = _loc19_ + _loc25_;
         this.btnSmall.y = _loc19_ + _loc24_;
         var _loc28_:Boolean = this.mStateData.IsByReferenceMode();
         this.btnSmall.visible = !_loc28_;
         this.btnMedium.visible = !_loc28_;
         this.btnLarge.visible = !_loc28_;
         this.btnFlash.visible = !_loc28_;
         this.btnOrientation.visible = !_loc28_;
         if(!this.mStateData.allow_change_orientation)
         {
            this.btnOrientation.enabled = false;
         }
         this.btnExpandFilters.visible = !_loc28_ || this.mStateData.camera_mode == PhotographyStateData.CAMERA_MODE_PUZZLE_BY_REFERENCE;
         switch(this.mStateData.camera_quality)
         {
            case PhotographyStateData.CAMERA_QUALITY_CHEAP:
               _loc20_ = SimCameraTunables.CAMERA_CHEAP_INNER_RECT_PERCENTAGE;
               _loc21_ = _loc12_ * _loc20_;
               _loc22_ = _loc13_ * _loc20_;
               _loc1_.drawRect(_loc14_ - _loc21_,_loc15_ - _loc22_,_loc11_.width * _loc20_,_loc11_.height * _loc20_);
               this.btnMedium.visible = false;
               this.btnLarge.visible = false;
               break;
            case PhotographyStateData.CAMERA_QUALITY_STANDARD:
               _loc20_ = SimCameraTunables.CAMERA_STANDARD_INNER_RECT_PERCENTAGE;
               _loc21_ = _loc12_ * _loc20_;
               _loc22_ = _loc13_ * _loc20_;
               _loc1_.drawRect(_loc14_ - _loc21_,_loc15_ - _loc22_,_loc11_.width * _loc20_,_loc11_.height * _loc20_);
               this.btnMedium.visible = !_loc28_;
               this.btnLarge.visible = false;
               break;
            case PhotographyStateData.CAMERA_QUALITY_EXPENSIVE:
            case PhotographyStateData.CAMERA_QUALITY_SUPER_EXPENSIVE:
            default:
               _loc20_ = SimCameraTunables.CAMERA_EXPENSIVE_INNER_RECT_PERCENTAGE;
               _loc21_ = _loc12_ * _loc20_;
               _loc22_ = _loc13_ * _loc20_;
               _loc44_ = _loc14_ - _loc12_;
               _loc45_ = _loc15_ - _loc13_;
               _loc46_ = _loc11_.width * _loc20_;
               _loc47_ = _loc11_.height * _loc20_;
               _loc1_.moveTo(_loc44_,_loc45_ + _loc47_);
               _loc1_.lineTo(_loc44_ + _loc11_.width,_loc45_ + _loc47_);
               _loc1_.moveTo(_loc44_,_loc45_ + _loc11_.height - _loc47_);
               _loc1_.lineTo(_loc44_ + _loc11_.width,_loc45_ + _loc11_.height - _loc47_);
               _loc1_.moveTo(_loc44_ + _loc46_,_loc45_);
               _loc1_.lineTo(_loc44_ + _loc46_,_loc45_ + _loc11_.height);
               _loc1_.moveTo(_loc44_ + _loc11_.width - _loc46_,_loc45_);
               _loc1_.lineTo(_loc44_ + _loc11_.width - _loc46_,_loc45_ + _loc11_.height);
               this.btnMedium.visible = !_loc28_;
               this.btnLarge.visible = !_loc28_;
         }
         if(!this.mStateData.allow_change_size)
         {
            this.btnSmall.enabled = this.btnSmall.visible = false;
            this.btnMedium.enabled = this.btnMedium.visible = false;
            this.btnLarge.enabled = this.btnLarge.visible = false;
         }
         switch(this.mStateData.camera_mode)
         {
            case PhotographyStateData.CAMERA_MODE_SELFIE:
            case PhotographyStateData.CAMERA_MODE_TRIPOD:
               this.mcSimRotationSlider.visible = !SystemUtils.UsingController;
               this.mcRotateBackground.visible = !SystemUtils.UsingController;
               break;
            default:
               this.mcSimRotationSlider.visible = false;
               this.mcRotateBackground.visible = false;
         }
         this.btnExpandFilters.enabled = !this.mStateData.filters_disabled;
         switch(this.mStateData.zoom_capability)
         {
            case PhotographyStateData.ZOOM_CAPABILITY_NONE:
               this.mcZoomSlider.visible = false;
               this.btnZoomOut.visible = false;
               this.btnZoomIn.visible = false;
               this.mcZoomBackground.visible = false;
               break;
            case PhotographyStateData.ZOOM_CAPABILITY_SHORT:
            case PhotographyStateData.ZOOM_CAPABILITY_LONG:
               this.mcZoomSlider.visible = true;
               this.btnZoomOut.visible = true;
               this.btnZoomIn.visible = true;
               this.mcZoomBackground.visible = true;
         }
         this.btnClose.x = _loc18_ - this.btnClose.width - SimCameraTunables.CLOSE_BUTTON_OFFSET;
         this.btnClose.y = _loc17_ + SimCameraTunables.CLOSE_BUTTON_OFFSET;
         this.btnPitchUp.y = _loc19_ + this.btnPitchUp.height * 0.5;
         this.btnRotateLeft.y = _loc19_ + this.btnPitchUp.height;
         this.btnRotateRight.y = _loc19_ + this.btnPitchUp.height;
         this.btnPitchDown.y = _loc19_ + this.btnPitchDown.height * 0.5 + this.btnPitchUp.height;
         this.btnRotateLeft.x = _loc18_ - (this.btnRotateRight.width + Math.max(this.btnPitchUp.width,this.btnPitchDown.width) + this.btnRotateLeft.width * 0.5) - SimCameraTunables.ROTATION_AND_PITCH_BUTTONS_X_OFFSET;
         this.btnRotateRight.x = _loc18_ - this.btnRotateRight.width * 0.5 - SimCameraTunables.ROTATION_AND_PITCH_BUTTONS_X_OFFSET;
         this.btnPitchUp.x = _loc18_ - (this.btnRotateRight.width + this.btnPitchUp.width * 0.5) - SimCameraTunables.ROTATION_AND_PITCH_BUTTONS_X_OFFSET;
         this.btnPitchDown.x = _loc18_ - (this.btnRotateRight.width + this.btnPitchDown.width * 0.5) - SimCameraTunables.ROTATION_AND_PITCH_BUTTONS_X_OFFSET;
         var _loc29_:Number = this.btnOrientation.x - this.mcCameraBackground.x;
         var _loc30_:Number = this.mcCameraBackground.x + this.mcCameraBackground.width - (this.btnFlash.x + this.btnFlash.width);
         this.btnCamera.y = _loc19_;
         this.btnCamera.x = _loc14_ - this.btnCamera.width * 0.5;
         this.btnFlash.y = _loc19_;
         this.btnFlash.x = _loc14_ - this.btnFlash.width * 0.5 + SimCameraTunables.FLASH_BUTTON_OFFSET_FROM_CENTER;
         this.mcSizeBackground.x = _loc16_;
         this.mcSizeBackground.y = _loc19_ - SimCameraTunables.BOTTOM_BUTTON_Y_OFFSET;
         this.mcCameraBackground.y = _loc19_ - SimCameraTunables.BOTTOM_BUTTON_Y_OFFSET;
         this.mcMoveBackground.y = _loc19_ - SimCameraTunables.BOTTOM_BUTTON_Y_OFFSET;
         var _loc31_:Number = Math.max(this.btnCamera.height,this.btnOrientation.height,this.btnFlash.height);
         this.txtPhotosRemaining.visible = !_loc5_.single_shot_mode;
         this.txtPhotosRemaining.text = KeysPhotography.PHOTOS_REMAINING.toString(_loc5_.max_photos);
         this.txtPhotosRemaining.y = this.btnCamera.y + _loc31_ + SimCameraTunables.PHOTOS_REMAINING_Y_OFFSET;
         this.txtPhotosRemaining.x = _loc14_ - this.txtPhotosRemaining.width * 0.5;
         this.mcCameraBackground.height = this.mOrigCameraBackgroundHeight;
         if(this.txtPhotosRemaining.visible)
         {
            this.mcCameraBackground.height += this.txtPhotosRemaining.height;
         }
         this.btnOrientation.y = _loc19_;
         this.btnOrientation.x = _loc14_ - this.btnOrientation.width * 0.5 - SimCameraTunables.ORIENTATION_BUTTON_X_OFFSET;
         this.mcCameraBackground.x = this.btnOrientation.x - _loc29_;
         this.mcSizeBackground.width = this.mcCameraBackground.x - this.mcSizeBackground.x;
         this.mcMoveBackground.x = _loc18_;
         this.mcMoveBackground.width = _loc18_ - (this.mcCameraBackground.x + this.mcCameraBackground.width);
         var _loc32_:Number = _loc17_ + _loc10_ * (_loc4_ ? SimCameraTunables.CAMERA_FILTER_Y_STAGE_FRAC_SP15 : SimCameraTunables.CAMERA_FILTER_Y_STAGE_FRAC);
         var _loc33_:Number = this.mcFilterGrid.width;
         var _loc34_:Number = this.mcFilterGrid.height;
         this.mcFilterGrid.x = _loc16_ - _loc33_ - SimCameraTunables.CAMERA_FILTER_BACKGROUND_MARGIN.mRight;
         this.mcFilterGrid.y = _loc32_ - _loc34_ * 0.5;
         this.mcFilterBackground.y = this.mcFilterGrid.y - SimCameraTunables.CAMERA_FILTER_BACKGROUND_MARGIN.mTop;
         this.mcFilterBackground.width = _loc33_ + SimCameraTunables.CAMERA_FILTER_BACKGROUND_MARGIN.Horizontal;
         this.mcFilterBackground.height = _loc34_ + SimCameraTunables.CAMERA_FILTER_BACKGROUND_MARGIN.Vertical;
         this.mcFilterBackground.x = _loc16_ - this.mcFilterBackground.width;
         this.btnExpandFilters.x = this.btnExpandFilters.Selected ? _loc16_ - this.btnExpandFilters.width * 0.5 - this.mcFilterBackground.width : _loc16_ - this.btnExpandFilters.width * 0.5;
         this.btnExpandFilters.y = _loc32_;
         var _loc35_:Number = this.mcZoomSlider.x - this.mcZoomBackground.x;
         var _loc36_:Number = this.btnZoomIn.y - this.mcZoomBackground.y;
         var _loc37_:Number = this.mcZoomBackground.height - this.mcZoomSlider.height;
         this.mcZoomSlider.height = SimCameraTunables.ZOOM_SLIDER_HEIGHT;
         this.mcZoomSlider.x = _loc18_ + SimCameraTunables.ZOOM_SLIDER_X_OFFSET;
         this.mcZoomSlider.y = _loc15_ - this.mcZoomSlider.height * 0.5;
         this.btnZoomOut.y = this.mcZoomSlider.y + this.mcZoomSlider.height + this.btnZoomOut.height * 0.5;
         this.btnZoomOut.x = _loc18_ + this.btnZoomOut.width * 0.5 + SimCameraTunables.ZOOM_BUTTONS_X_OFFSET;
         this.btnZoomIn.y = this.mcZoomSlider.y - this.btnZoomIn.height * 0.5;
         this.btnZoomIn.x = _loc18_ + this.btnZoomOut.height * 0.5 + SimCameraTunables.ZOOM_BUTTONS_X_OFFSET;
         this.mcZoomBackground.y = this.btnZoomIn.y - _loc36_;
         this.mcZoomBackground.x = this.mcZoomSlider.x - _loc35_;
         this.mcZoomBackground.height = this.mcZoomSlider.height + _loc37_;
         var _loc38_:Number = this.mcSimRotationSlider.x - this.mcRotateBackground.x;
         var _loc39_:Number = this.mcSimRotationSlider.y - this.mcRotateBackground.y;
         var _loc40_:Number = this.mcRotateBackground.width - this.mcSimRotationSlider.height;
         this.mcRotateBackground.x = _loc16_;
         this.mcSimRotationSlider.x = _loc16_ + _loc38_;
         this.mcRotateBackground.y = this.mcCameraBackground.y + this.mcCameraBackground.height + SimCameraTunables.ROTATION_SLIDER_Y_OFFSET;
         this.mcSimRotationSlider.y = this.mcRotateBackground.y + _loc39_;
         this.mcRotateBackground.width = _loc18_ - _loc16_;
         this.mcSimRotationSlider.height = this.mcRotateBackground.width - _loc40_;
         var _loc41_:Number = CommunicationManager.CallGameService("CameraGetZoomRatio",0) as Number;
         this.mcZoomSlider.SetCurrentValue(_loc41_,false,true,false);
         _loc42_ = CommunicationManager.CallGameService("CameraGetSimRotationRatio",0,true) as Number;
         var _loc43_:Number = (this.mcSimRotationSlider.MaxValue - this.mcSimRotationSlider.MinValue) * _loc42_;
         this.mcSimRotationSlider.SetCurrentValue(_loc43_,false,true,false);
         if(_loc4_)
         {
            this.mcMoodSelector.SetData(this.mStateData);
            this.mcMoodSelector.x = _loc16_ - this.mcMoodSelector.width - SimCameraTunables.MOOD_SELECTOR_X_OFFSET;
            this.mcMoodSelector.y = _loc17_ + _loc10_ * SimCameraTunables.MOOD_SELECTOR_Y_STAGE_FRAC_SP15 - this.mcMoodSelector.height * 0.5 + SimCameraTunables.MOOD_SELECTOR_Y_OFFSET;
         }
         else
         {
            this.mcMoodSelector.visible = false;
         }
      }
      
      protected function OnFlashClicked(param1:PushButtonEvent) : void
      {
         var _loc2_:Selectability = this.btnFlash.GetExtension(Selectability) as Selectability;
         _loc2_.Selected = !_loc2_.Selected;
         this.btnFlash.TooltipExt.SetText(_loc2_.Selected ? KeysPhotography.FLASH_SELECTED : KeysPhotography.FLASH_DESELECTED);
      }
      
      protected function OnFilterExpandClicked(param1:PushButtonEvent) : void
      {
         var _loc2_:Selectability = this.btnExpandFilters.GetExtension(Selectability) as Selectability;
         this.ExpandFilterMenu(!_loc2_.Selected);
      }
      
      protected function ExpandFilterMenu(param1:Boolean) : void
      {
         var _loc2_:Selectability = this.btnExpandFilters.GetExtension(Selectability) as Selectability;
         if(_loc2_.Selected != param1)
         {
            _loc2_.Selected = param1;
            this.mcFilterGrid.visible = param1;
            this.mcFilterBackground.visible = param1;
            if(param1)
            {
               this.btnExpandFilters.x -= this.mcFilterBackground.width;
               this.btnExpandFilters.TooltipExt.SetText(KeysPhotography.FILTER_BUTTON_OPEN);
            }
            else
            {
               this.btnExpandFilters.x += this.mcFilterBackground.width;
               this.btnExpandFilters.TooltipExt.SetText(KeysPhotography.FILTER_BUTTON_CLOSED);
            }
         }
      }
      
      protected function OnFilterClick(param1:GridEvent) : void
      {
         CommunicationManager.CallGameService("PhotographySetFilter",param1.mData as SimCameraFilterData);
      }
      
      protected function OnCameraClicked(param1:Object) : void
      {
         var _loc4_:Object = null;
         var _loc2_:Object = new Object();
         _loc2_["x"] = this.mCameraRect.x;
         _loc2_["y"] = this.mCameraRect.y;
         _loc2_["width"] = this.mCameraRect.width;
         _loc2_["height"] = this.mCameraRect.height;
         _loc2_["size"] = this.mPhotoSizeSelectionGroup.SelectedIndex;
         _loc2_["flash"] = this.btnFlash.Selected;
         if(this.mStateData.camera_mode == PhotographyStateData.CAMERA_MODE_DECORATOR)
         {
            _loc2_["take_second_capture"] = true;
            _loc2_["second_size"] = PhotographyStateData.CAMERA_PHOTO_SIZE_EXTRA_LARGE;
         }
         else
         {
            _loc2_["take_second_capture"] = false;
         }
         var _loc3_:Object = CommunicationManager.CallGameService("PhotographyTakePhoto",_loc2_);
         if(_loc3_)
         {
            if("picturesLeft" in _loc3_)
            {
               this.UpdateRemainingPhotos(_loc3_["picturesLeft"] as uint);
            }
            if("tookPhoto" in _loc3_ && _loc3_["tookPhoto"] == true)
            {
               _loc4_ = new Object();
               _loc4_.bSuppressSound = true;
               _loc4_.bForceNoUI = true;
               CommunicationManager.SendUIMessage("TriggerScreenshotRequest",_loc4_);
            }
         }
         this.A11yCaptureResult(_loc3_);
      }
      
      public function A11yCaptureResult(result:Object) : void
      {
         try
         {
            var manager:Object = getDefinitionByName("olympus.core.TooltipManager");
            manager["getInstance"]()["A11yPhotographyResult"](this,result,this.txtPhotosRemaining.text);
         }
         catch(e:Error) { }
      }

      protected function OnCloseClicked(param1:PushButtonEvent) : void
      {
         CommunicationManager.CallGameService("PhotographyLeaveMode",null);
      }
      
      protected function OnRotateLeftPress(param1:PushButtonEvent) : void
      {
         this.AddContinuousMoveTimer(this.StartLeftContinuousRotation);
      }
      
      protected function OnRotateLeftClicked(param1:PushButtonEvent) : void
      {
         var _loc2_:Boolean = !this.mbIsCameraRotating;
         this.StopCameraRotation();
         if(_loc2_)
         {
            CommunicationManager.CallGameService("CameraRotate",SimCameraTunables.LEFT_CAMERA_ROTATION_DEGREES);
         }
      }
      
      protected function OnRotateRightPress(param1:PushButtonEvent) : void
      {
         this.AddContinuousMoveTimer(this.StartRightContinuousRotation);
      }
      
      protected function OnRotateRightClicked(param1:PushButtonEvent) : void
      {
         var _loc2_:Boolean = !this.mbIsCameraRotating;
         this.StopCameraRotation();
         if(_loc2_)
         {
            CommunicationManager.CallGameService("CameraRotate",SimCameraTunables.RIGHT_CAMERA_ROTATION_DEGREES);
         }
      }
      
      protected function OnRotateReleaseOutside(param1:PushButtonEvent) : void
      {
         this.StopCameraRotation();
      }
      
      protected function OnPitchUpPress(param1:PushButtonEvent) : void
      {
         this.AddContinuousMoveTimer(this.StartUpContinuousPitch);
      }
      
      protected function OnPitchUpClicked(param1:PushButtonEvent) : void
      {
         var _loc2_:Boolean = !this.mbIsCameraRotating;
         this.StopCameraPitch();
         if(_loc2_)
         {
            CommunicationManager.CallGameService("CameraPitch",SimCameraTunables.UP_CAMERA_PITCH_DEGREES,true);
         }
      }
      
      protected function OnPitchDownPress(param1:PushButtonEvent) : void
      {
         this.AddContinuousMoveTimer(this.StartDownContinuousPitch);
      }
      
      protected function OnPitchDownClicked(param1:PushButtonEvent) : void
      {
         var _loc2_:Boolean = !this.mbIsCameraRotating;
         this.StopCameraPitch();
         if(_loc2_)
         {
            CommunicationManager.CallGameService("CameraPitch",SimCameraTunables.DOWN_CAMERA_PITCH_DEGREES,true);
         }
      }
      
      protected function OnPitchReleaseOutside(param1:PushButtonEvent) : void
      {
         this.StopCameraPitch();
      }
      
      protected function OnOrientationClicked(param1:PushButtonEvent) : void
      {
         this.mbLandscapeMode = !this.mbLandscapeMode;
         this.DrawCameraUI();
      }
      
      protected function OnZoomInPress(param1:PushButtonEvent) : void
      {
         this.AddContinuousMoveTimer(this.StartContinuousZoomIn);
      }
      
      protected function OnZoomIn(param1:PushButtonEvent) : void
      {
         var _loc2_:Boolean = !this.mbIsCameraZooming;
         this.StopCameraZoom();
         if(_loc2_)
         {
            CommunicationManager.CallGameService("CameraZoomIn",0);
         }
      }
      
      protected function OnZoomOutPress(param1:PushButtonEvent) : void
      {
         this.AddContinuousMoveTimer(this.StartContinuousZoomOut);
      }
      
      protected function OnZoomReleaseOutside(param1:PushButtonEvent) : void
      {
         this.StopCameraZoom();
      }
      
      protected function OnZoomOut(param1:PushButtonEvent) : void
      {
         var _loc2_:Boolean = !this.mbIsCameraZooming;
         this.StopCameraZoom();
         if(_loc2_)
         {
            CommunicationManager.CallGameService("CameraZoomOut",0);
         }
      }
      
      protected function OnZoomSliderSnap(param1:SmoothSliderEvent) : void
      {
         CommunicationManager.CallGameService("CameraZoom",param1.mSliderValue);
      }
      
      protected function OnZoomSliderSlide(param1:SmoothSliderEvent) : void
      {
         CommunicationManager.CallGameService("CameraZoom",param1.mSliderValue);
      }
      
      protected function OnZoomSliderDragStateChange(param1:SmoothSliderEvent) : void
      {
         this.mbIsZoomSliderDragging = param1.type == SmoothSliderEvent.DRAG_START;
      }
      
      protected function OnSimRotationSnap(param1:SmoothSliderEvent) : void
      {
         CommunicationManager.CallGameService("CameraSimRotation",param1.mSliderValue,true);
      }
      
      protected function OnSimRotationSlide(param1:SmoothSliderEvent) : void
      {
         CommunicationManager.CallGameService("CameraSimRotation",param1.mSliderValue,true);
      }
      
      protected function OnSimRotationDragStateChange(param1:SmoothSliderEvent) : void
      {
         this.mbIsSimSliderDragging = param1.type == SmoothSliderEvent.DRAG_START;
      }
      
      protected function AddContinuousMoveTimer(param1:Function) : void
      {
         this.StopCameraRotation();
         Ticker.Add(this,SimCameraTunables.CONTINUOUS_CAMERA_TIMER_DELAY,param1);
      }
      
      protected function StartLeftContinuousRotation() : void
      {
         this.mbIsCameraRotating = true;
         CommunicationManager.CallGameService("CameraRotateStart",SimCameraTunables.LEFT_CONTINUOUS_CAMERA_ROTATION_SPEED);
         Ticker.Remove(this);
      }
      
      protected function StartRightContinuousRotation() : void
      {
         this.mbIsCameraRotating = true;
         CommunicationManager.CallGameService("CameraRotateStart",SimCameraTunables.RIGHT_CONTINUOUS_CAMERA_ROTATION_SPEED);
         Ticker.Remove(this);
      }
      
      protected function StopCameraRotation() : void
      {
         Ticker.Remove(this);
         if(this.mbIsCameraRotating)
         {
            this.mbIsCameraRotating = false;
            CommunicationManager.CallGameService("CameraRotateStop",0);
         }
      }
      
      protected function StartUpContinuousPitch() : void
      {
         this.mbIsCameraRotating = true;
         CommunicationManager.CallGameService("CameraPitchStart",SimCameraTunables.UP_CONTINUOUS_CAMERA_PITCH_SPEED,true);
         Ticker.Remove(this);
      }
      
      protected function StartDownContinuousPitch() : void
      {
         this.mbIsCameraRotating = true;
         CommunicationManager.CallGameService("CameraPitchStart",SimCameraTunables.DOWN_CONTINUOUS_CAMERA_PITCH_SPEED,true);
         Ticker.Remove(this);
      }
      
      protected function StopCameraPitch() : void
      {
         Ticker.Remove(this);
         if(this.mbIsCameraRotating)
         {
            this.mbIsCameraRotating = false;
            CommunicationManager.CallGameService("CameraPitchStop",0,true);
         }
      }
      
      protected function StartContinuousZoomIn() : void
      {
         this.mbIsCameraZooming = true;
         CommunicationManager.CallGameService("CameraZoomStart",SimCameraTunables.CONTINUOUS_CAMERA_ZOOM_IN_SPEED);
         Ticker.Remove(this);
      }
      
      protected function StartContinuousZoomOut() : void
      {
         this.mbIsCameraZooming = true;
         CommunicationManager.CallGameService("CameraZoomStart",SimCameraTunables.CONTINUOUS_CAMERA_ZOOM_OUT_SPEED);
         Ticker.Remove(this);
      }
      
      protected function StopCameraZoom() : void
      {
         Ticker.Remove(this);
         if(this.mbIsCameraZooming)
         {
            this.mbIsCameraZooming = false;
            CommunicationManager.CallGameService("CameraZoomStop",0);
         }
      }
      
      protected function OnZoomChanged(param1:Object) : void
      {
         var _loc3_:Number = NaN;
         if(this.mbIsZoomSliderDragging)
         {
            return;
         }
         var _loc2_:Number = param1["zoomRatio"] as Number;
         _loc3_ = param1["targetRatio"] as Number;
         var _loc4_:Number = Math.round(_loc3_ / SimCameraTunables.CAMERA_ZOOM_SNAP_INTERVAL) * SimCameraTunables.CAMERA_ZOOM_SNAP_INTERVAL;
         var _loc5_:Number = this.mcZoomSlider.Value;
         if(_loc5_ == _loc4_)
         {
            return;
         }
         if(_loc5_ < _loc4_ && _loc5_ > _loc2_)
         {
            return;
         }
         if(_loc5_ > _loc4_ && _loc5_ < _loc2_)
         {
            return;
         }
         this.mcZoomSlider.SetCurrentValue(_loc2_,false,true,false);
      }
      
      protected function OnRotationChanged(param1:Object) : void
      {
         var _loc2_:Slider = null;
         var _loc3_:Number = NaN;
         var _loc5_:Number = NaN;
         var _loc6_:Number = NaN;
         if(this.mbIsSimSliderDragging)
         {
            return;
         }
         _loc2_ = this.mcSimRotationSlider;
         _loc3_ = param1["rotationRatio"] as Number;
         var _loc4_:Number = (_loc2_.MaxValue - _loc2_.MinValue) * _loc3_;
         _loc5_ = param1["targetRatio"] as Number;
         _loc6_ = Math.round(_loc5_ / SimCameraTunables.CAMERA_SIM_ROTATION_SNAP_INTERVAL) * SimCameraTunables.CAMERA_SIM_ROTATION_SNAP_INTERVAL;
         var _loc7_:Number = (_loc2_.MaxValue - _loc2_.MinValue) * _loc6_;
         var _loc8_:Number = _loc2_.Value;
         if(_loc8_ == _loc7_)
         {
            return;
         }
         if(_loc8_ < _loc7_ && _loc8_ > _loc4_)
         {
            return;
         }
         if(_loc8_ > _loc7_ && _loc8_ < _loc4_)
         {
            return;
         }
         _loc2_.SetCurrentValue(_loc4_,false,true,false);
      }
      
      protected function InitGamepad() : void
      {
         var _loc1_:InputAction = null;
         var _loc2_:InputAction = null;
         var _loc3_:InputAction = null;
         var _loc4_:InputAction = null;
         var _loc5_:InputAction = null;
         var _loc6_:InputAction = null;
         var _loc7_:InputAction = null;
         var _loc8_:InputAction = null;
         var _loc9_:InputAction = null;
         var _loc10_:InputAction = null;
         var _loc11_:InputAction = null;
         var _loc12_:InputAction = null;
         this.mInputAdapter = new SimCameraInputAdapter();
         this.mInputAdapter.OnConfirmCall(this.OnAdapterConfirm);
         this.mInputAdapter.OnBackCall(this.OnAdapterBack);
         if(!this.mStateData.IsByReferenceMode())
         {
            this.ExpandFilterMenu(true);
            this.mFilterAdapter = new GridInputAdapter(this.mcFilterGrid.mGridLayout as GridLayout);
            this.mFilterAdapter.SetHighlightedIndex(0);
            this.mPoseAdapter = new GridInputAdapter(this.mcMoodSelector.mcSelectionGrid.mGridLayout as GridLayout);
            this.mPoseAdapter.SetHighlightedIndex(0);
            if(this.mStateData.allow_change_orientation)
            {
               _loc6_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(GameplayActionCodes.TOGGLE_ORIENTATION)).CallFunction(this.HandleToggleOrientationAction).SetLegendKey(KeysConsole.CAMERA_TOGGLE_ORIENTATION);
               this.mInputAdapter.AddInputAction(_loc6_);
            }
            _loc1_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(GameplayActionCodes.TOGGLE_FLASH)).CallFunction(this.HandleToggleFlashAction).SetLegendKey(KeysConsole.CAMERA_TOGGLE_FLASH);
            _loc2_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(ActionCodes.NAVIGATE_LEFT)).CallFunction(this.HandleLeftAction).SetLegendKey(KeysConsole.FILTER_LEFT);
            _loc3_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(ActionCodes.NAVIGATE_RIGHT)).CallFunction(this.HandleRightAction).SetLegendKey(KeysConsole.FILTER_RIGHT);
            _loc4_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(ActionCodes.NAVIGATE_UP)).CallFunction(this.HandleUpAction).SetLegendKey(KeysConsole.FILTER_UP);
            _loc5_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(ActionCodes.NAVIGATE_DOWN)).CallFunction(this.HandleDownAction).SetLegendKey(KeysConsole.FILTER_DOWN);
            this.mInputAdapter.AddInputActions([_loc1_,_loc2_,_loc3_,_loc4_,_loc5_]);
            if(this.mStateData.ShowMoodCategories)
            {
               _loc7_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(GameplayActionCodes.TOGGLE_FILTER_POSE)).CallFunction(this.HandleToggleFilterPose).SetLegendKey(KeysConsole.SWITCH_TO_POSE);
               this.mInputAdapter.AddInputAction(_loc7_);
            }
            if(this.mStateData.camera_mode == PhotographyStateData.CAMERA_MODE_TRIPOD)
            {
               _loc8_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(ActionCodes.LEFT_STICK_MOVE_FAKE)).SetLegendKey(KeysConsole.MOVE_CAMERA);
               this.mInputAdapter.AddInputAction(_loc8_);
            }
            else if(this.mStateData.camera_mode == PhotographyStateData.CAMERA_MODE_SELFIE)
            {
               _loc8_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(ActionCodes.LEFT_STICK_MOVE_FAKE)).SetLegendKey(KeysConsole.CAS_ROTATE_SIM);
               this.mInputAdapter.AddInputAction(_loc8_);
            }
         }
         if(this.mStateData.zoom_capability != PhotographyStateData.ZOOM_CAPABILITY_NONE)
         {
            _loc9_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(ActionCodes.TRIGGER_RIGHT,true)).CallFunction(this.HandleZoomInStartAction).SetLegendKey(KeysConsole.FREECAM_ZOOM_IN);
            _loc10_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(ActionCodes.TRIGGER_RIGHT,false)).CallFunction(this.HandleZoomInStopAction);
            _loc11_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(ActionCodes.TRIGGER_LEFT,true)).CallFunction(this.HandleZoomOutStartAction).SetLegendKey(KeysConsole.FREECAM_ZOOM_OUT);
            _loc12_ = InputAction.WhenTriggered(InputTrigger.FromActionCode(ActionCodes.TRIGGER_LEFT,false)).CallFunction(this.HandleZoomOutStopAction);
            this.mInputAdapter.AddInputActions([_loc9_,_loc10_,_loc11_,_loc12_]);
         }
         this.mPhotoSizeAdapter = InputAdapterFactory.BidirectionalFromSelectableGroup(this.mPhotoSizeSelectionGroup);
         this.mPhotoSizeAdapter.SetTabbingSelectionMode(true);
         if(this.mPhotoSizeAdapter.GetVisibleObjects().length > 1)
         {
            this.mPhotoSizeAdapter.SetTabLegendLocKeys(KeysConsole.DECREASE_PHOTO_SIZE,KeysConsole.INCREASE_PHOTO_SIZE);
         }
         MouseKeyboardVisibilityExtension.Add(this.btnRotateLeft);
         MouseKeyboardVisibilityExtension.Add(this.btnRotateRight);
         MouseKeyboardVisibilityExtension.Add(this.btnPitchDown);
         MouseKeyboardVisibilityExtension.Add(this.btnPitchUp);
         if(SystemUtils.UsingController)
         {
            NavManager.Instance.FocusWidgetForward(WidgetName);
         }
         if(SystemUtils.UsingMouseKeyboard)
         {
            NavManager.Instance.AddToControllerSimulatedStack(mName);
         }
      }
      
      protected function OnAdapterConfirm() : void
      {
         this.OnCameraClicked(null);
      }
      
      protected function OnAdapterBack() : void
      {
         CommunicationManager.CallGameService("PhotographyLeaveMode",null);
      }
      
      protected function HandleToggleOrientationAction() : void
      {
         this.mbLandscapeMode = !this.mbLandscapeMode;
         this.DrawCameraUI();
      }
      
      protected function HandleToggleFlashAction() : void
      {
         var _loc1_:Selectability = this.btnFlash.GetExtension(Selectability) as Selectability;
         _loc1_.Selected = !_loc1_.Selected;
         this.btnFlash.TooltipExt.SetText(_loc1_.Selected ? KeysPhotography.FLASH_SELECTED : KeysPhotography.FLASH_DESELECTED);
      }
      
      protected function HandleLeftAction() : void
      {
         if(this.mbPoseSelected)
         {
            this.mPoseAdapter.HighlightDirectionAndConfirm(-1,0);
            this.mcMoodSelector.SetMood();
         }
         else
         {
            this.mFilterAdapter.HighlightDirectionAndConfirm(-1,0);
         }
      }
      
      protected function HandleRightAction() : void
      {
         if(this.mbPoseSelected)
         {
            this.mPoseAdapter.HighlightDirectionAndConfirm(1,0);
            this.mcMoodSelector.SetMood();
         }
         else
         {
            this.mFilterAdapter.HighlightDirectionAndConfirm(1,0);
         }
      }
      
      protected function HandleUpAction() : void
      {
         if(this.mbPoseSelected)
         {
            this.mPoseAdapter.HighlightDirectionAndConfirm(0,-1);
            this.mcMoodSelector.SetMood();
         }
         else
         {
            this.mFilterAdapter.HighlightDirectionAndConfirm(0,-1);
         }
      }
      
      protected function HandleDownAction() : void
      {
         if(this.mbPoseSelected)
         {
            this.mPoseAdapter.HighlightDirectionAndConfirm(0,1);
            this.mcMoodSelector.SetMood();
         }
         else
         {
            this.mFilterAdapter.HighlightDirectionAndConfirm(0,1);
         }
      }
      
      protected function HandleToggleFilterPose() : void
      {
         this.mbPoseSelected = !this.mbPoseSelected;
         var _loc1_:InputAction = this.mInputAdapter.GetFirstInputAction(GameplayActionCodes.TOGGLE_FILTER_POSE);
         if(this.mbPoseSelected)
         {
            this.mPoseAdapter.SetHighlightedIndex(this.mPoseAdapter.GetHighlightedIndex(),true);
            _loc1_.SetLegendKey(KeysConsole.SWITCH_TO_FILTER);
         }
         else
         {
            this.mFilterAdapter.SetHighlightedIndex(this.mFilterAdapter.GetHighlightedIndex(),true);
            _loc1_.SetLegendKey(KeysConsole.SWITCH_TO_POSE);
         }
         this.SetAdapterLegend();
      }
      
      protected function SetAdapterLegend() : void
      {
         var _loc1_:InputAction = this.mInputAdapter.GetFirstInputAction(ActionCodes.NAVIGATE_UP);
         var _loc2_:InputAction = this.mInputAdapter.GetFirstInputAction(ActionCodes.NAVIGATE_DOWN);
         var _loc3_:InputAction = this.mInputAdapter.GetFirstInputAction(ActionCodes.NAVIGATE_LEFT);
         var _loc4_:InputAction = this.mInputAdapter.GetFirstInputAction(ActionCodes.NAVIGATE_RIGHT);
         if(this.mbPoseSelected)
         {
            _loc1_.SetLegendKey(KeysConsole.POSE_UP);
            _loc2_.SetLegendKey(KeysConsole.POSE_DOWN);
            _loc3_.SetLegendKey(KeysConsole.POSE_LEFT);
            _loc4_.SetLegendKey(KeysConsole.POSE_RIGHT);
         }
         else
         {
            _loc1_.SetLegendKey(KeysConsole.FILTER_UP);
            _loc2_.SetLegendKey(KeysConsole.FILTER_DOWN);
            _loc3_.SetLegendKey(KeysConsole.FILTER_LEFT);
            _loc4_.SetLegendKey(KeysConsole.FILTER_RIGHT);
         }
      }
      
      protected function Tick() : void
      {
         var _loc2_:Number = NaN;
         var _loc3_:Number = NaN;
         var _loc1_:Point = GamepadAnalogSticks.GetLeftStickValuesWithDeadzone();
         if(_loc1_.x != 0)
         {
            _loc2_ = this.mSimRotationValue + _loc1_.x;
            CommunicationManager.CallGameService("CameraSimRotation",_loc2_,true);
            this.mSimRotationValue = _loc2_;
         }
         if(this.mStateData.camera_mode == PhotographyStateData.CAMERA_MODE_TRIPOD)
         {
            _loc3_ = _loc1_.y;
            if(_loc3_ != 0 || this.mLastVerticalMoveVelocity != 0)
            {
               CommunicationManager.CallGameService("CameraMoveVertical",_loc3_,true);
            }
            this.mLastVerticalMoveVelocity = _loc3_;
         }
      }
      
      protected function HandleOnExited() : void
      {
         this.mPhotoSizeAdapter.Exit();
         Ticker.Remove(this.mSelfieTickerObj);
      }
      
      override public function Enter(param1:EnterParams = null) : IInputFocusable
      {
         return this.mInputAdapter.Enter();
      }
      
      override public function OnEntered(param1:EnterParams = null) : void
      {
         super.OnEntered(param1);
         if(this.mPhotoSizeAdapter.GetVisibleObjects().length > 1)
         {
            this.mPhotoSizeAdapter.Enter();
         }
         if(this.mStateData.camera_mode == PhotographyStateData.CAMERA_MODE_SELFIE || this.mStateData.camera_mode == PhotographyStateData.CAMERA_MODE_TRIPOD)
         {
            Ticker.Add(this.mSelfieTickerObj,0,this.Tick);
         }
         this.mInputAdapter.OnExitedCall(this.HandleOnExited);
      }
      
      protected function HandleUsingControllerToggled() : void
      {
         var _loc1_:Slider = this.mcZoomSlider;
         if(SystemUtils.UsingController)
         {
            this.RemoveButtonEventListeners();
            _loc1_.SnapInterval = 0;
            this.ExpandFilterMenu(true);
         }
         else
         {
            this.AddButtonEventListeners();
            _loc1_.SnapInterval = SimCameraTunables.CAMERA_ZOOM_SNAP_INTERVAL;
         }
         switch(this.mStateData.camera_mode)
         {
            case PhotographyStateData.CAMERA_MODE_SELFIE:
            case PhotographyStateData.CAMERA_MODE_TRIPOD:
               this.mcSimRotationSlider.visible = !SystemUtils.UsingController;
               this.mcRotateBackground.visible = !SystemUtils.UsingController;
               break;
            default:
               this.mcSimRotationSlider.visible = false;
               this.mcRotateBackground.visible = false;
         }
      }
      
      protected function RemoveButtonEventListeners() : void
      {
         var _loc1_:Button = this.btnRotateLeft;
         _loc1_.removeEventListener(PushButtonEvent.PRESS,this.OnRotateLeftPress,false);
         _loc1_.removeEventListener(PushButtonEvent.RELEASE_OUT,this.OnRotateReleaseOutside,false);
         _loc1_.removeEventListener(PushButtonEvent.CLICK,this.OnRotateLeftClicked,false);
         _loc1_ = this.btnRotateRight;
         _loc1_.removeEventListener(PushButtonEvent.PRESS,this.OnRotateRightPress,false);
         _loc1_.removeEventListener(PushButtonEvent.RELEASE_OUT,this.OnRotateReleaseOutside,false);
         _loc1_.removeEventListener(PushButtonEvent.CLICK,this.OnRotateRightClicked,false);
         _loc1_ = this.btnPitchUp;
         _loc1_.removeEventListener(PushButtonEvent.PRESS,this.OnPitchUpPress,false);
         _loc1_.removeEventListener(PushButtonEvent.RELEASE_OUT,this.OnPitchReleaseOutside,false);
         _loc1_.removeEventListener(PushButtonEvent.CLICK,this.OnPitchUpClicked,false);
         _loc1_ = this.btnPitchDown;
         _loc1_.removeEventListener(PushButtonEvent.PRESS,this.OnPitchDownPress,false);
         _loc1_.removeEventListener(PushButtonEvent.RELEASE_OUT,this.OnPitchReleaseOutside,false);
         _loc1_.removeEventListener(PushButtonEvent.CLICK,this.OnPitchDownClicked,false);
      }
      
      protected function AddButtonEventListeners() : void
      {
         var _loc1_:Button = this.btnRotateLeft;
         _loc1_.addEventListener(PushButtonEvent.PRESS,this.OnRotateLeftPress,false,0,true);
         _loc1_.addEventListener(PushButtonEvent.RELEASE_OUT,this.OnRotateReleaseOutside,false,0,true);
         _loc1_.addEventListener(PushButtonEvent.CLICK,this.OnRotateLeftClicked,false,0,true);
         _loc1_ = this.btnRotateRight;
         _loc1_.addEventListener(PushButtonEvent.PRESS,this.OnRotateRightPress,false,0,true);
         _loc1_.addEventListener(PushButtonEvent.RELEASE_OUT,this.OnRotateReleaseOutside,false,0,true);
         _loc1_.addEventListener(PushButtonEvent.CLICK,this.OnRotateRightClicked,false,0,true);
         _loc1_ = this.btnPitchUp;
         _loc1_.addEventListener(PushButtonEvent.PRESS,this.OnPitchUpPress,false,0,true);
         _loc1_.addEventListener(PushButtonEvent.RELEASE_OUT,this.OnPitchReleaseOutside,false,0,true);
         _loc1_.addEventListener(PushButtonEvent.CLICK,this.OnPitchUpClicked,false,0,true);
         _loc1_ = this.btnPitchDown;
         _loc1_.addEventListener(PushButtonEvent.PRESS,this.OnPitchDownPress,false,0,true);
         _loc1_.addEventListener(PushButtonEvent.RELEASE_OUT,this.OnPitchReleaseOutside,false,0,true);
         _loc1_.addEventListener(PushButtonEvent.CLICK,this.OnPitchDownClicked,false,0,true);
      }
      
      protected function HandleZoomInStartAction() : void
      {
         this.mZoomDir = SimCameraInputAdapter.ZOOM_IN;
         this.mInputAdapter.SetZoomDirection(this.mZoomDir);
      }
      
      protected function HandleZoomInStopAction() : void
      {
         if(this.mZoomDir == SimCameraInputAdapter.ZOOM_IN)
         {
            this.mZoomDir = SimCameraInputAdapter.ZOOM_STOP;
            this.mInputAdapter.SetZoomDirection(this.mZoomDir);
         }
      }
      
      protected function HandleZoomOutStartAction() : void
      {
         this.mZoomDir = SimCameraInputAdapter.ZOOM_OUT;
         this.mInputAdapter.SetZoomDirection(this.mZoomDir);
      }
      
      protected function HandleZoomOutStopAction() : void
      {
         if(this.mZoomDir == SimCameraInputAdapter.ZOOM_OUT)
         {
            this.mZoomDir = SimCameraInputAdapter.ZOOM_STOP;
            this.mInputAdapter.SetZoomDirection(this.mZoomDir);
         }
      }
   }
}

