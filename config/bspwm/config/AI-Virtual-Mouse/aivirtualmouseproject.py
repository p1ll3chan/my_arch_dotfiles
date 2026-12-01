import cv2
import numpy as np
import HandTrackingModule as htm
import time
import autopy
import math

################# CONFIGURATION THRESHOLDS #################
CAMERA_INDEX = 0
wCam, hCam = 640, 480
frameR = 100
smoothening = 7
PINCH_THRESHOLD = 30
############################################################

pTime = 0
plocX, plocY = 0, 0
clocX, clocY = 0, 0

left_pinch_active = False
right_pinch_active = False

last_action_text = ""
last_action_time = 0.0

cap = cv2.VideoCapture(CAMERA_INDEX)
cap.set(3, wCam)
cap.set(4, hCam)

detector = htm.handDetector(maxHands=1)
wScr, hScr = autopy.screen.size()

def is_finger_extended(lmList, mcp_idx, tip_idx, palm_width):
    dist = math.hypot(lmList[tip_idx][1] - lmList[mcp_idx][1], lmList[tip_idx][2] - lmList[mcp_idx][2])
    return dist > 0.85 * palm_width

while True:
    success, img = cap.read()
    if not success:
        print("Failed to read from camera. Retrying...")
        continue

    img = detector.findHands(img, draw=True)
    lmList, bbox = detector.findPosition(img, draw=False)

    current_time = time.time()

    if len(lmList) != 0:
        palm_width = math.hypot(lmList[5][1] - lmList[17][1], lmList[5][2] - lmList[17][2])
        if palm_width == 0:
            palm_width = 1.0

        index_extended = is_finger_extended(lmList, 5, 8, palm_width)
        middle_extended = is_finger_extended(lmList, 9, 12, palm_width)
        ring_extended = is_finger_extended(lmList, 13, 16, palm_width)
        pinky_extended = is_finger_extended(lmList, 17, 20, palm_width)

        dist_thumb_index = math.hypot(lmList[4][1] - lmList[8][1], lmList[4][2] - lmList[8][2])
        dist_thumb_middle = math.hypot(lmList[4][1] - lmList[12][1], lmList[4][2] - lmList[12][2])

        gesture_detected = False

        if not gesture_detected and dist_thumb_index < PINCH_THRESHOLD:
            if not left_pinch_active:
                autopy.mouse.click()
                left_pinch_active = True
                last_action_text = "LEFT CLICK"
                last_action_time = current_time
            
            cv2.line(img, (lmList[4][1], lmList[4][2]), (lmList[8][1], lmList[8][2]), (0, 255, 0), 3)
            cv2.circle(img, (lmList[4][1], lmList[4][2]), 10, (0, 255, 0), cv2.FILLED)
            cv2.circle(img, (lmList[8][1], lmList[8][2]), 10, (0, 255, 0), cv2.FILLED)
            gesture_detected = True

        if dist_thumb_index >= PINCH_THRESHOLD:
            left_pinch_active = False

        if not gesture_detected and dist_thumb_middle < PINCH_THRESHOLD:
            if not right_pinch_active:
                autopy.mouse.click(button=autopy.mouse.Button.RIGHT)
                right_pinch_active = True
                last_action_text = "RIGHT CLICK"
                last_action_time = current_time
            
            cv2.line(img, (lmList[4][1], lmList[4][2]), (lmList[12][1], lmList[12][2]), (255, 255, 0), 3)
            cv2.circle(img, (lmList[4][1], lmList[4][2]), 10, (255, 255, 0), cv2.FILLED)
            cv2.circle(img, (lmList[12][1], lmList[12][2]), 10, (255, 255, 0), cv2.FILLED)
            gesture_detected = True

        if dist_thumb_middle >= PINCH_THRESHOLD:
            right_pinch_active = False

        if not gesture_detected and index_extended and not middle_extended and not ring_extended and not pinky_extended:
            if not left_pinch_active and dist_thumb_index >= PINCH_THRESHOLD:
                x1, y1 = lmList[8][1:]
                
                x3 = np.interp(x1, (frameR, wCam-frameR), (0, wScr))
                y3 = np.interp(y1, (frameR, hCam-frameR), (0, hScr))

                clocX = plocX + (x3 - plocX) / smoothening
                clocY = plocY + (y3 - plocY) / smoothening

                autopy.mouse.move(wScr - clocX, clocY)
                plocX, plocY = clocX, clocY
                
                last_action_text = "MOVE"
                last_action_time = current_time
                
                cv2.circle(img, (x1, y1), 15, (255, 0, 255), cv2.FILLED)

    cv2.rectangle(img, (frameR, frameR), (wCam-frameR, hCam-frameR), (255, 0, 255), 2)

    cTime = time.time()
    fps = 1 / (cTime - pTime) if (cTime - pTime) > 0 else 0
    pTime = cTime
    cv2.putText(img, f"FPS: {int(fps)}", (20, 40), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (255, 0, 0), 2)

    if current_time - last_action_time < 1.0 and last_action_text != "":
        color = (255, 0, 255)
        if "LEFT CLICK" in last_action_text:
            color = (0, 255, 0)
        elif "RIGHT CLICK" in last_action_text:
            color = (255, 255, 0)
            
        cv2.putText(img, last_action_text, (20, 80), cv2.FONT_HERSHEY_SIMPLEX, 1.0, color, 3)

    cv2.imshow("AI Virtual Mouse", img)
    
    if cv2.waitKey(1) == 27:
        break

cap.release()
cv2.destroyAllWindows()